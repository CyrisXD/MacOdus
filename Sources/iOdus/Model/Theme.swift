import SwiftUI

/// Colors and sizes for the dashboard look. Values are for a 1920x1080 frame;
/// views scale them with `Theme.scale(for:)`.
enum Theme {
    // Monochrome zinc, after sudolabs.nz: near-black pages, grey surfaces, white type.
    static let accent = Color(red: 0.322, green: 0.322, blue: 0.357)        // zinc-600, filled highlights under white text
    static let accentBright = Color(red: 0.894, green: 0.894, blue: 0.906)  // zinc-200, highlighted text and icons
    static let background = Color(red: 0.035, green: 0.035, blue: 0.043)    // zinc-950
    /// The default page background: a soft charcoal-to-black gradient.
    static let backdropGradient = LinearGradient(colors: [Color(red: 0.122, green: 0.122, blue: 0.137), background],
                                                 startPoint: .top, endPoint: .bottom)
    static var backdrop: LinearGradient { backdropGradient }
    static let tile = Color(red: 0.153, green: 0.153, blue: 0.165)          // zinc-800
    static let tileFocused = Color(red: 0.247, green: 0.247, blue: 0.275)   // zinc-700
    static let textPrimary = Color(red: 0.957, green: 0.957, blue: 0.961)   // zinc-100
    static let textSecondary = Color(red: 0.631, green: 0.631, blue: 0.667) // zinc-400
    static let focusRing = Color.white

    static let cornerRadius: CGFloat = 6
    static let sidePadding: CGFloat = 96

    // Face button colors for the hint bar.
    static let buttonA = Color(red: 0.42, green: 0.75, blue: 0.27)
    static let buttonB = Color(red: 0.89, green: 0.23, blue: 0.20)
    static let buttonX = Color(red: 0.16, green: 0.49, blue: 0.89)
    static let buttonY = Color(red: 0.98, green: 0.74, blue: 0.13)

    /// The scale for a window size, so that the layout keeps its proportions.
    static func scale(for size: CGSize) -> CGFloat {
        max(0.5, min(size.width / 1920, size.height / 1080))
    }
}
