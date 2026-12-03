#if DEBUG
import AppKit

/// Debug builds only: lets a script drive the running app and capture its window
/// when screen capture is not possible (a locked Mac). Post the distributed
/// notification `nz.sudolabs.iodus.dev` with one command as the object:
/// up, down, left, right, confirm, back, x, skipsetup, store, or capture:<file.png>.
@MainActor
enum DevRemote {
    static func install() {
        DistributedNotificationCenter.default().addObserver(
            forName: Notification.Name("nz.sudolabs.iodus.dev"), object: nil, queue: .main
        ) { note in
            guard let command = note.object as? String else { return }
            MainActor.assumeIsolated { run(command) }
        }
    }

    private static func run(_ command: String) {
        let model = AppModel.shared
        switch command {
        case "up": model.move(.up)
        case "down": model.move(.down)
        case "left": model.move(.left)
        case "right": model.move(.right)
        case "confirm": model.confirm()
        case "back": model.back()
        case "x": model.xPressed()
        case "skipsetup": model.setup = nil
        case "store": model.openStore()
        case "settings": model.open(shortcut: Shortcut(id: "settings", title: "", symbol: ""))
        case "library": model.open(shortcut: Shortcut(id: "library", title: "", symbol: ""))
        case "downloads": model.open(shortcut: Shortcut(id: "downloads", title: "", symbol: ""))
        case "y": model.focusSearch()
        default:
            if command.hasPrefix("open:"), let game = model.games.first(where: {
                $0.title.localizedCaseInsensitiveContains(command.dropFirst(5)) }) { model.openDetail(game.id) }
            if command.hasPrefix("capture:") { capture(to: String(command.dropFirst(8))) }
            if command.hasPrefix("gamerpic:"), let tiff = model.gamerpic?.tiffRepresentation,
               let png = NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:]) {
                try? png.write(to: URL(fileURLWithPath: String(command.dropFirst(9))))
            }
            if command.hasPrefix("drag:") { drag(String(command.dropFirst(5))) }
        }
    }

    /// `drag:x1,y1,x2,y2` in window points from the top left: a mouse press, ten
    /// moves 16 ms apart and a release, sent to the window as real mouse events.
    private static func drag(_ spec: String) {
        let v = spec.split(separator: ",").compactMap { Double($0) }
        guard v.count == 4, let window = NSApp.windows.first(where: \.isVisible),
              let height = window.contentView?.bounds.height else { return }
        let time = ProcessInfo.processInfo.systemUptime
        func send(_ type: NSEvent.EventType, _ t: Double, step: Int) {
            let x = v[0] + (v[2] - v[0]) * t, y = v[1] + (v[3] - v[1]) * t
            guard let event = NSEvent.mouseEvent(
                with: type, location: NSPoint(x: x, y: height - y), modifierFlags: [],
                timestamp: time + Double(step) * 0.016, windowNumber: window.windowNumber,
                context: nil, eventNumber: 0, clickCount: 1, pressure: type == .leftMouseUp ? 0 : 1)
            else { return }
            window.sendEvent(event)
        }
        send(.leftMouseDown, 0, step: 0)
        for i in 1...10 { send(.leftMouseDragged, Double(i) / 10, step: i) }
        send(.leftMouseUp, 1, step: 11)
    }

    /// Draws the window's content in the app itself, so no screen capture is needed.
    private static func capture(to path: String) {
        guard let view = NSApp.windows.first(where: \.isVisible)?.contentView,
              let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return }
        view.cacheDisplay(in: view.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
    }
}
#endif
