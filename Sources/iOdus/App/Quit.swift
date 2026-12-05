import Foundation

/// The steps at the end of iOdus. They stop the download, the game, the
/// Xbox service, the bridge, and the social channel, so that no CLI process
/// is left without an owner. The CLI processes get SIGINT: they stop in
/// their normal way and keep their files.
@MainActor
enum QuitSteps {
    private static var done = false

    /// Runs the steps one time. A second call does nothing.
    static func run() {
        guard !done else { return }
        done = true
        let model = AppModel.shared
        model.downloads.stopForQuit()
        model.launcher.shutdown()
        model.socialChannel?.stop()
        model.socialChannel = nil
    }
}

/// SIGTERM and SIGHUP (for example a closed Terminal window) stop iOdus in the
/// same way as a normal quit, so that no download or game is left without an owner.
enum QuitSignals {
    nonisolated(unsafe) private static var sources: [DispatchSourceSignal] = []

    static func install() {
        for number in [SIGTERM, SIGHUP] {
            signal(number, SIG_IGN)
            let source = DispatchSource.makeSignalSource(signal: number, queue: .main)
            source.setEventHandler {
                MainActor.assumeIsolated { QuitSteps.run() }
                exit(0)
            }
            source.resume()
            sources.append(source)
        }
    }
}
