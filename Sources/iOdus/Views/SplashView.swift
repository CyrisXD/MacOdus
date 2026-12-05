import AVFoundation
import SwiftUI

/// The launch splash: shown at least `minimum` seconds, and for as long as the
/// account is being checked or the library is loading. It fades out on its own.
struct SplashOverlay: View {
    @EnvironmentObject private var model: AppModel
    @State private var played = false
    static let minimum: Double = 2.6

    private var visible: Bool { !played || model.account == .checking || model.account == .loading }

    var body: some View {
        ZStack {
            if visible {
                SplashView(status: status)
                    .transition(.opacity.combined(with: .scale(scale: 1.04)))
            }
        }
        .animation(.easeInOut(duration: 0.6), value: visible)
        .task {
            try? await Task.sleep(for: .seconds(Self.minimum))
            played = true
        }
    }

    private var status: String {
        switch model.account {
        case .checking: "Checking your account"
        case .loading: "Loading your Game Pass library"
        default: ""
        }
    }
}

/// The motion graphic: keycaps ripple in from the centre, the icon settles,
/// the title tracks in, then a soft white backlight sweeps across the keys
/// while things load.
struct SplashView: View {
    let status: String
    @State private var start = Date()
    @State private var sound: AVAudioPlayer?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geo in
            let s = Theme.scale(for: geo.size)
            TimelineView(.animation(paused: reduceMotion)) { timeline in
                let t = reduceMotion ? 2.0 : timeline.date.timeIntervalSince(start)
                ZStack {
                    Theme.backdropGradient
                    Canvas { context, size in Self.drawKeys(context, size, t: t, sweep: !reduceMotion) }
                    VStack(spacing: 26 * s) {
                        icon(s, t)
                        title(s, t)
                        Text(status.isEmpty ? " " : status)
                            .font(.system(size: 20 * s, weight: .medium))
                            .foregroundStyle(Theme.textSecondary)
                            .opacity(ease(t, 1.3, 0.6))
                            .animation(.easeInOut(duration: 0.3), value: status)
                    }
                }
            }
        }
        .ignoresSafeArea()
        .task { await playSword() }
    }

    /// The sword-draw swoosh (peak 0.2 s into the file), started so it lands on the blade slash.
    private func playSword() async {
        guard AppSettings.launchSound else { return }
        let url = Bundle.main.url(forResource: "splash-sword", withExtension: "mp3")
            ?? URL(fileURLWithPath: #filePath).deletingLastPathComponent()
                .appendingPathComponent("../../../Resources/splash-sword.mp3").standardizedFileURL
        guard let player = try? AVAudioPlayer(contentsOf: url) else { return }
        player.volume = 0.6
        player.prepareToPlay()
        sound = player
        try? await Task.sleep(for: .seconds(Self.slashStart - 0.05 - start.distance(to: Date())))
        player.play()
    }

    /// When the blade slash starts crossing the keys, and how long it takes.
    static let slashStart = 1.5, slashLength = 0.45

    private func icon(_ s: CGFloat, _ t: Double) -> some View {
        let p = ease(t, 0.25, 0.9)
        let pulse = 0.5 + 0.5 * sin(max(0, t - 1.2) * 2.2)
        return Image(nsImage: NSApp.applicationIconImage)
            .resizable()
            .interpolation(.high)
            .frame(width: 220 * s, height: 220 * s)
            .shadow(color: .black.opacity(0.5), radius: 24 * s, y: 14 * s)
            .background {
                // The glow sits behind the icon without taking layout space.
                RadialGradient(colors: [Color.white.opacity(0.22), Color.white.opacity(0)],
                               center: .center, startRadius: 0, endRadius: 260 * s)
                    .frame(width: 520 * s, height: 520 * s)
                    .opacity(p * (0.45 + 0.25 * pulse))
            }
        .scaleEffect(0.82 + 0.18 * p)
        .offset(y: (1 - p) * 30 * s)
        .opacity(p)
    }

    private func title(_ s: CGFloat, _ t: Double) -> some View {
        let p = ease(t, 0.75, 0.8)
        return Text("MacOdus")
            .font(.system(size: 64 * s, weight: .bold, design: .rounded))
            .tracking((1 - p) * 22 * s)
            .foregroundStyle(LinearGradient(colors: [.white, Color(white: 0.78)], startPoint: .top, endPoint: .bottom))
            .offset(y: (1 - p) * 14 * s)
            .opacity(p)
    }

    /// 0 before `delay`, 1 after `delay + duration`, ease-out cubic between.
    private func ease(_ t: Double, _ delay: Double, _ duration: Double) -> Double {
        Self.ease(t, delay, duration)
    }

    static func ease(_ t: Double, _ delay: Double, _ duration: Double) -> Double {
        let x = min(1, max(0, (t - delay) / duration))
        return 1 - pow(1 - x, 3)
    }

    static func drawKeys(_ context: GraphicsContext, _ size: CGSize, t: Double, sweep: Bool) {
        let key = max(56, size.width / 17), gap = key * 0.14, radius = key * 0.14
        let centre = CGPoint(x: size.width / 2, y: size.height / 2)
        let reach = hypot(size.width, size.height) / 2
        let faceTop = Theme.tile, faceBottom = Color(red: 0.094, green: 0.094, blue: 0.106)  // zinc-800 to zinc-900
        // The blade: one fast, bright diagonal slash across the keys, in time with the sword sound.
        let u = (t - slashStart) / slashLength
        let blade = -size.width * 0.3 + min(1, max(0, u)) * size.width * 1.9
        let bladeOn = sweep && u > 0 && u < 1 ? 1.0 : 0
        // Then the backlight: a slow band that crosses the screen every 3.2 s.
        let loopStart = slashStart + 0.9
        let phase = ((t - loopStart) / 3.2).truncatingRemainder(dividingBy: 1)
        let band = -size.width * 0.3 + max(0, phase) * size.width * 1.9
        let lit = sweep ? ease(t, loopStart, 0.8) : 0
        var row = 0
        var y = gap
        while y < size.height {
            var x = -key * 0.5 + CGFloat(row % 3) * key * 0.37
            while x < size.width {
                let cap = CGRect(x: x, y: y, width: key, height: key)
                let d = hypot(cap.midX - centre.x, cap.midY - centre.y) / reach
                // Keys ripple in from the centre outward, and stay quiet behind the logo.
                let appear = ease(t, 0.05 + d * 0.8, 0.55)
                let quiet = min(1, max(0, (d - 0.12) / 0.4))
                let alpha = appear * (0.18 + 0.5 * quiet)
                if alpha > 0.01 {
                    var k = context
                    k.opacity = alpha
                    let lift = (1 - appear) * key * 0.25
                    let face = Path(roundedRect: cap.offsetBy(dx: 0, dy: lift), cornerRadius: radius)
                    k.fill(Path(roundedRect: cap.offsetBy(dx: 0, dy: lift + key * 0.04), cornerRadius: radius), with: .color(.black.opacity(0.55)))
                    k.fill(face, with: .linearGradient(Gradient(colors: [faceTop, faceBottom]),
                                                       startPoint: CGPoint(x: 0, y: cap.minY), endPoint: CGPoint(x: 0, y: cap.maxY)))
                    let diagonal = cap.midX + cap.midY * 0.45
                    let edge = bladeOn * exp(-pow((diagonal - blade) / (key * 0.9), 2))
                    let glow = max(lit * exp(-pow((diagonal - band) / (key * 2.4), 2)), edge * 2.2)
                    if glow > 0.02 {
                        k.fill(face, with: .color(.white.opacity(0.10 * glow)))
                        k.stroke(face, with: .color(.white.opacity(0.45 * glow)), lineWidth: 1.5)
                    }
                }
                x += key + gap
            }
            y += key + gap
            row += 1
        }
    }
}
