// Forza Horizon 6's software exception chain (engine patches 0023, 0024 and 0025), from this proxy, in the
// game's own process, instead of a replaced ntdll.dll.
//
// FH6's protection runs about 14,500 deliberate invalid instructions a second, each one an exception its own
// vectored handler steps over. Under Rosetta and Wine each costs a trip through macOS's signal, Wine's
// dispatcher and NtContinue. The chain shortens the trip: when the handler has dealt with one and the thread's
// next instruction is another invalid one of the kinds the protection uses (exception_chain/guaranteed_ud.h),
// or one a few simple instructions away (the bridge: a byte load, register arithmetic, then a jump), the
// handler is called again at once with the next exception, without leaving the dispatcher. Played A/B on
// 2026-11-25, same route: with it 58.4 frames a second and 2.4% of seconds holding a frame over 100 ms;
// without it 48.1 and 68.6%, unplayable. Its logic is the patched file's, unchanged but for the call it
// makes (exception_chain/software_exception_chain.h says how).
//
// How it is reached in iOdus (changed from MacGameFix, which hooks CrossOver Preview 41303's ntdll.dll at fixed
// addresses). CrossOver 26.3's ntdll.dll calls each vectored handler directly from dispatch_exception:
//     lea rcx,[rsp+0x50]; call rbp; mov r12d,eax        48 8d 4c 24 50 ff d5 41 89 c4
// with the EXCEPTION_POINTERS at [rsp+0x50] and the handler in rbp. The hook finds that sequence in ntdll's
// code (exactly once, 8-byte aligned, or nothing is changed), writes a stub into int3 padding of ntdll
// (lea rcx,[rsp+0x58]; mov rdx,rbp; movabs rax,chain_entry; jmp rax) and replaces the first 7 bytes with
// "call stub; nop; nop" in one 8-byte compare-and-exchange. chain_entry returns to the nops, and
// dispatch_exception goes on as before. The game's identity guard (software_chain_enabled) is MacGameFix's.
//
// Part of MacGameFix -- https://github.com/MathiasKowoll/MacGameFix
// SPDX-License-Identifier: GPL-3.0-or-later
#ifndef MGF_EXCEPTION_CHAIN_H
#define MGF_EXCEPTION_CHAIN_H

#include <windows.h>
#include <winternl.h>
#include <string.h>

#ifndef STATUS_VARIABLE_NOT_FOUND
#define STATUS_VARIABLE_NOT_FOUND ((NTSTATUS)0xC0000100)
#endif
#ifndef RTL_CONSTANT_STRING
#define RTL_CONSTANT_STRING(s) {sizeof(s) - sizeof((s)[0]), sizeof(s), (PWSTR)(s)}
#endif
#ifndef C_ASSERT
#define C_ASSERT(e) _Static_assert(e, #e)
#endif

NTSYSAPI PIMAGE_NT_HEADERS NTAPI RtlImageNtHeader(PVOID);
NTSYSAPI NTSTATUS NTAPI RtlQueryEnvironmentVariable_U(PWSTR, PUNICODE_STRING, PUNICODE_STRING);
NTSYSAPI BOOLEAN NTAPI RtlEqualUnicodeString(const UNICODE_STRING *, const UNICODE_STRING *, BOOLEAN);
NTSYSAPI NTSTATUS NTAPI NtReadVirtualMemory(HANDLE, const void *, void *, SIZE_T, SIZE_T *);
NTSYSAPI NTSTATUS NTAPI NtQueryPerformanceCounter(LARGE_INTEGER *, LARGE_INTEGER *);

#define MemoryBasicInformation 0
NTSYSAPI NTSTATUS NTAPI NtQueryVirtualMemory(HANDLE, PVOID, int, PVOID, SIZE_T, SIZE_T *);

// The TEB, PEB and process parameters fields the chain reads, at their x86-64 offsets: mingw's winternl.h
// keeps these structures opaque.
struct chain_parameters { BYTE reserved[0x60]; UNICODE_STRING ImagePathName; };
struct chain_peb {
    BYTE reserved0[2]; BYTE BeingDebugged; BYTE reserved1[0xd];
    void *ImageBaseAddress; void *Ldr; struct chain_parameters *ProcessParameters;
};
struct chain_teb {
    BYTE reserved0[0x40]; struct { HANDLE UniqueProcess, UniqueThread; } ClientId;
    BYTE reserved1[0x60 - 0x50]; struct chain_peb *Peb;
};
_Static_assert(__builtin_offsetof(struct chain_teb, Peb) == 0x60, "TEB.Peb");
_Static_assert(__builtin_offsetof(struct chain_peb, ProcessParameters) == 0x20, "PEB.ProcessParameters");
static struct chain_teb *chain_teb(void) { return (struct chain_teb *)NtCurrentTeb(); }

typedef LONG (*chain_thunk_t)(EXCEPTION_POINTERS *, void *);
static chain_thunk_t chain_thunk;
static LONG chain_call(EXCEPTION_POINTERS *ptrs, void *handler) { return chain_thunk(ptrs, handler); }

#define NtCurrentTeb() chain_teb()
#include "exception_chain/software_exception_chain.h"
#undef NtCurrentTeb

static LONG chain_thunk_call(EXCEPTION_POINTERS *ptrs, void *handler) { return ((PVECTORED_EXCEPTION_HANDLER)handler)(ptrs); }
static const BYTE chain_site_bytes[] = {0x48, 0x8d, 0x4c, 0x24, 0x50, 0xff, 0xd5, 0x41, 0x89, 0xc4};
#define CHAIN_STUB_SIZE 20
static volatile LONG chain_installed;

// Called by dispatch_exception, through the stub, in place of the handler call, for each handler.
static LONG chain_entry(EXCEPTION_POINTERS *ptrs, void *handler)
{
    EXCEPTION_RECORD *rec = ptrs->ExceptionRecord;
    if (rec->ExceptionCode == EXCEPTION_ILLEGAL_INSTRUCTION && software_chain_enabled())
        return call_vectored_handlers_with_chain(rec, ptrs->ContextRecord, ptrs, handler);
    return chain_thunk(ptrs, handler);
}

// 1 when the chain is in place, 0 when the game, the switch or ntdll.dll is not the one it is for. *why
// says which.
static int chain_install(const char **why)
{
    BYTE *base = (BYTE *)GetModuleHandleW(L"ntdll.dll"), *site = NULL, *stub = NULL, code[CHAIN_STUB_SIZE];
    IMAGE_NT_HEADERS *nt; IMAGE_SECTION_HEADER *sec; DWORD old; LONG64 *word, before, after;
    UINT64 target = (UINT64)(ULONG_PTR)chain_entry; INT32 rel; unsigned i, found = 0; SIZE_T k, run;
    *why = "in place";
    if (chain_installed) return 1;
    chain_thunk = chain_thunk_call;
    if (!software_chain_enabled()) { *why = "not a tested Forza Horizon 6 build (WINE_SOFTWARE_EXCEPTION_CHAIN=1 opts in), or the variable is off"; return 0; }
    if (!base || !(nt = RtlImageNtHeader(base))) { *why = "no ntdll.dll to look at"; return 0; }
    sec = IMAGE_FIRST_SECTION(nt);
    for (i = 0; i < nt->FileHeader.NumberOfSections; i++, sec++) {
        BYTE *p = base + sec->VirtualAddress; SIZE_T n = sec->Misc.VirtualSize;
        if (!(sec->Characteristics & IMAGE_SCN_MEM_EXECUTE)) continue;
        for (k = 0, run = 0; k + sizeof(chain_site_bytes) <= n; k++) {
            if (!memcmp(p + k, chain_site_bytes, sizeof(chain_site_bytes))) { site = p + k; found++; }
            run = p[k] == 0xcc ? run + 1 : 0;
            // keep one int3 before the stub, so the code ahead of the padding still ends in padding
            if (!stub && run == CHAIN_STUB_SIZE + 1) stub = p + k - CHAIN_STUB_SIZE + 1;
        }
    }
    if (found != 1) { *why = "ntdll.dll does not call the vectored handlers the way CrossOver 26.3's does"; return 0; }
    if ((ULONG_PTR)site & 7) { *why = "the handler call in ntdll.dll is not 8-byte aligned"; return 0; }
    if (!stub) { *why = "no int3 padding in ntdll.dll for the stub"; return 0; }
    rel = (INT32)(stub - (site + 5));
    if ((INT64)(stub - (site + 5)) != rel) { *why = "the stub is out of reach of the call"; return 0; }
    // lea rcx,[rsp+0x58] (the pointers, one return address further); mov rdx,rbp; movabs rax,chain_entry; jmp rax
    code[0] = 0x48; code[1] = 0x8d; code[2] = 0x4c; code[3] = 0x24; code[4] = 0x58;
    code[5] = 0x48; code[6] = 0x89; code[7] = 0xea;
    code[8] = 0x48; code[9] = 0xb8; memcpy(code + 10, &target, 8); code[18] = 0xff; code[19] = 0xe0;
    if (!VirtualProtect(stub, CHAIN_STUB_SIZE, PAGE_EXECUTE_READWRITE, &old)) { *why = "ntdll.dll's padding could not be made writable"; return 0; }
    memcpy(stub, code, CHAIN_STUB_SIZE);
    VirtualProtect(stub, CHAIN_STUB_SIZE, old, &old);
    FlushInstructionCache(GetCurrentProcess(), stub, CHAIN_STUB_SIZE);
    word = (LONG64 *)site;
    if (!VirtualProtect(site, 8, PAGE_EXECUTE_READWRITE, &old)) { *why = "ntdll.dll's code could not be made writable"; return 0; }
    before = *word; after = before;
    ((BYTE *)&after)[0] = 0xe8; memcpy((BYTE *)&after + 1, &rel, 4); ((BYTE *)&after)[5] = 0x90; ((BYTE *)&after)[6] = 0x90;
    if (InterlockedCompareExchange64(word, after, before) != before) *why = "ntdll.dll's call changed under the hook";
    else {
        chain_installed = 1;
        if (!software_chain_validated)
            *why = "in place (opted in on a game build MacGameFix has not tested: if the game crashes, remove WINE_SOFTWARE_EXCEPTION_CHAIN=1)";
    }
    VirtualProtect(site, 8, old, &old);
    FlushInstructionCache(GetCurrentProcess(), site, 8);
    return chain_installed;
}

#endif
