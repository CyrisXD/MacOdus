# MacOdus

**Your Xbox PC games, on your Mac.** MacOdus is a native macOS app that installs
your Xbox PC games (owned and PC Game Pass) and plays them with Wine and Apple's
D3DMetal. It looks and feels like a console dashboard, so you can drive it with a
game controller from the couch.

![MacOdus opening, its launch screen, and the home screen with recent games](docs/media/macodus-launch.gif)

> **Unofficial project.** MacOdus is not affiliated with, endorsed by, or
> sponsored by Microsoft, Xbox, Apple, CodeWeavers, Xodus, Xodus Nexus, or
> burghr and iOdus. It is an experimental build based on iOdus. Use it at your
> own risk.

## Contents

- [Features](#features)
- [Screenshots](#screenshots)
- [Requirements](#requirements)
- [Install](#install)
- [Quick start](#quick-start)
- [Controls](#controls)
- [Known limits](#known-limits)
- [Built on iOdus](#built-on-iodus)
- [Technical notes and building from source](#technical-notes-and-building-from-source)
- [Licenses and credits](#licenses-and-credits)

## Features

- **Library:** all your owned and Game Pass games, with Store art, filters
  (All, Owned, Game Pass, Installed), and search.
- **Install and play:** a download queue with pause and resume. MacOdus starts
  each game with Wine and D3DMetal, and stops it cleanly, so the game saves.
- **Game runtimes:** Game Porting Toolkit 3.0, a Wine 11 runtime, and a
  D3DMetal 4 beta runtime for newer DirectX 12 games such as Forza Horizon 6.
  Choose a default, or a runtime for each game.
- **Cloud saves:** a sync status on each game page, an upload when a game quits,
  a choice when the Mac and cloud saves differ, and save backups.
- **Achievements:** a popup over the game when you unlock one, an achievement
  hub, and each game's list.
- **Social:** friends (online first) and Xbox messages.
- **Store:** what is new, leaving, and coming to PC Game Pass, the full catalog,
  trending games, trailers and screenshots.
- **Cloud streaming:** games on Xbox Cloud Gaming play in the official web player,
  inside MacOdus.
- **Made for the Mac:** a native SwiftUI app with a controller-first dashboard,
  full screen or windowed, with mouse and keyboard support too.

## Screenshots

![The home screen with recent games](docs/screenshots/home.jpg)

| Library | Store |
|---|---|
| ![The library of owned and Game Pass games](docs/screenshots/library.jpg) | ![The Store with PC Game Pass lists](docs/screenshots/store.jpg) |
| **Game page** | **Achievements** |
| ![A game page with Play, Stream and media](docs/screenshots/game-page.jpg) | ![The achievements hub](docs/screenshots/achievements.jpg) |

## Requirements

- A Mac with Apple silicon and **macOS 15** or later.
- **Rosetta 2**. MacOdus installs it for you during setup.
- A Microsoft account with Xbox games (owned, or Game Pass for PC).
- About 1 GB of free space for the runtime, plus space for your games.

## Install

MacOdus has no published release yet, so for now you
[build it from source](docs/TECHNICAL.md#build-from-source).

MacOdus builds are not signed with an Apple Developer ID. The first time you open
one, right-click the app and choose **Open**.

MacOdus keeps its own folders (`~/Library/Application Support/MacOdus` and
`~/Games/MacOdus`), so it can be installed next to iOdus. Both apps share the
Xbox sign-in stored in the Keychain.

## Quick start

1. Open MacOdus and sign in with your Microsoft account.
2. Follow the setup steps:
   1. Install Rosetta (macOS asks for your administrator password).
   2. Accept Apple's license for D3DMetal, and let MacOdus download the Game
      Porting Toolkit runtime. If Game Porting Toolkit 3.0 is already in
      `/Applications`, MacOdus can copy it.
3. Choose a game and press **Install**. MacOdus shows the size and your free
   space first.
4. When the download finishes, press **Play**.

The first start of a runtime prepares its Wine prefix, so it takes longer.

## Controls

MacOdus is made for the **Xbox Wireless Controller**, which works everywhere in
the app; other controllers that macOS supports work too. A keyboard and mouse
also work.

| Controller | Keyboard | Action |
|---|---|---|
| D-pad or left stick | Arrow keys | Move |
| A | Return | Select |
| B | Escape | Back |
| X | | The page's second action (for example, the next library filter) |
| Y | "/" or Cmd+F | Search |
| LB and RB | | Switch tabs |
| Xbox button | | Home |

You can also click every tile and button with the mouse.

## Known limits

- **Forza Horizon 6** plays at 60 fps on an M5 Max with the D3DMetal 4 beta
  runtime (macOS 26 or later), but it still has a slight hitch. A fix is in
  progress.
- **Anti-cheat and online play:** anti-cheat services do not run on a Mac, so
  online modes that need them are not available. When a download starts,
  MacOdus reads the package's file list, and if the game ships anti-cheat, it
  pauses and asks whether to continue. For games that ship with Easy
  Anti-Cheat and have an offline mode, you can turn on **Play without Easy
  Anti-Cheat** in the game's settings (off by default, at your own risk) to play
  locally. It uses Epic Online Services' own null anti-cheat client.
- **Encrypted DLLs:** a few games keep their DLLs encrypted too (not only the
  game executable). The default Wine 7.7 runtime cannot start them yet.
- **Achievements** that games track as events (rather than unlocking directly)
  stay on your Mac for now, because their upload format is not public.
- **Group messages** show in the inbox, but you cannot reply to them yet.

## Built on iOdus

MacOdus started as a fork of [iOdus](https://github.com/burghr/iOdus) by
[burghr](https://github.com/burghr), and its foundation is their work: the Xbox
integration, the game runtimes, and the save sync. MacOdus has since gone its own
way, with its own look and its own experimental features, such as DLSS through
MetalFX, per-game Metal backends, and more game recipes.

- For the original app, use [iOdus](https://github.com/burghr/iOdus).
- Fixes made here are offered back to iOdus as pull requests.
- Please report MacOdus problems [here](https://github.com/CyrisXD/MacOdus/issues),
  not on the iOdus tracker.

The Xbox account work is done by the backend,
[MacOdus-backend](https://github.com/CyrisXD/MacOdus-backend), a fork of the iOdus
backend [iodus-xodus](https://github.com/burghr/iodus-xodus/tree/iodus), which is
itself a fork of [Xodus](https://github.com/xodus-gaming/xodus) with the
[Xodus Nexus](https://github.com/domsvoboda/xodus-nexus) backend patches.

## Technical notes and building from source

[`docs/TECHNICAL.md`](docs/TECHNICAL.md) covers how to build MacOdus and its
backend, how it works inside, the game runtimes, saves, achievements, the files
and folders it uses, and development and testing. To contribute, see
[`CONTRIBUTING.md`](CONTRIBUTING.md).

## Licenses and credits

- **MacOdus:** the code in this repository, based on
  [iOdus](https://github.com/burghr/iOdus) by burghr, under the GNU General
  Public License version 3 ([LICENSE](LICENSE)). You can use, change, and share
  it. If you share a changed version, you must share its source under the same
  license.
- **App bundle:** `Contents/Resources/LICENSES` has the license texts and
  `SOURCES.md`, which names the exact source commits of the build.
- **Backend:** [Xodus](https://github.com/xodus-gaming/xodus) (GPL-3.0) with the
  backend patches of [Xodus Nexus](https://github.com/domsvoboda/xodus-nexus)
  (MIT). If you give someone a MacOdus build that includes `xodus-cli`, the GPL
  requires that they can get the source of that backend.
- **Game Porting Toolkit and D3DMetal:** Apple's software, under Apple's license.
  MacOdus downloads the [Gcenx build](https://github.com/Gcenx/game-porting-toolkit)
  after you accept the license, and the app does not contain D3DMetal. The
  D3DMetal 4 beta package is Apple's files, unchanged, distributed free of
  charge for non-commercial use under Apple's license (sections 2A(iii) and 2C).
  They are not under the MacOdus license.
- **Wine 11 runtime:** Wine and the CodeWeavers changes (LGPL 2.1 or later),
  GnuTLS (LGPL 2.1 or later), Nettle and GMP (LGPL 3 or GPL 2), FreeType
  (FreeType License or GPL 2), and SDL2 (zlib License). The runtime package has
  the license texts and a source offer.
- **Xbox runtime DLLs:** built from the Xodus Wine source (LGPL 2.1 or later)
  with the patches in `scripts/nexus-runtime-patches/` (a copy of 36 runtime
  patches of Xodus Nexus, MIT; see its `NOTICE.md`) and `scripts/runtime-patches/`.
- **Launch sound:** "Draw Sword" by the Freesound community on Pixabay, under
  the Pixabay Content License.
