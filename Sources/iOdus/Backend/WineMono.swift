import CryptoKit
import Foundation

/// Wine Mono: Wine's .NET runtime. The runtimes do not ship it, so a game with
/// mixed-mode .NET DLLs stops with an mscoree assertion. iOdus downloads it from
/// WineHQ into the runtime (share/wine/mono) for the games whose recipe needs it.
enum WineMono {
    /// The version that the runtimes' mscoree.dll loads (CrossOver 26.3, Wine 11).
    static let version = "10.4.1"
    static let url = URL(string: "https://dl.winehq.org/wine/wine-mono/\(version)/wine-mono-\(version)-x86.tar.xz")!
    static let sha256 = "a16606ef0724202e6a6848ece6e0cbba64d11e2f11aefe744af1d93c6d9f99bb"

    static func folder(in runtimeRoot: URL) -> URL {
        runtimeRoot.appendingPathComponent("share/wine/mono/wine-mono-\(version)", isDirectory: true)
    }

    static func isInstalled(in runtimeRoot: URL) -> Bool {
        FileManager.default.fileExists(atPath: folder(in: runtimeRoot).appendingPathComponent("lib").path)
    }
}

extension GameRuntime {
    /// Downloads Wine Mono, checks it, and unpacks it into the runtime.
    func installWineMono(session: URLSession = .shared) async throws {
        let fm = FileManager.default
        let (temporary, response) = try await session.download(from: WineMono.url)
        defer { try? fm.removeItem(at: temporary) }
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw BackendError.failed("Wine Mono could not be downloaded.")
        }
        let hash = SHA256.hash(data: try Data(contentsOf: temporary)).map { String(format: "%02x", $0) }.joined()
        guard hash == WineMono.sha256 else { throw BackendError.failed("Wine Mono does not match its checksum.") }
        // Unpack beside the target, then move it in: a stopped unpack leaves no half folder.
        let target = WineMono.folder(in: root)
        let staging = target.deletingLastPathComponent().appendingPathComponent(".unpack-\(UUID().uuidString)")
        try fm.createDirectory(at: staging, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: staging) }
        let tar = Process()
        tar.executableURL = URL(fileURLWithPath: "/usr/bin/tar")
        tar.arguments = ["-xJf", temporary.path, "-C", staging.path]
        try tar.run()
        await Task.detached { tar.waitUntilExit() }.value
        let unpacked = staging.appendingPathComponent(target.lastPathComponent)
        guard tar.terminationStatus == 0, fm.fileExists(atPath: unpacked.path) else {
            throw BackendError.failed("Wine Mono could not be unpacked.")
        }
        try? fm.removeItem(at: target)
        try fm.moveItem(at: unpacked, to: target)
    }
}
