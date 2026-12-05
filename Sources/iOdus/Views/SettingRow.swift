import SwiftUI

/// What sits at the right end of a settings row, so each row shows what A does.
enum SettingAccessory {
    case none
    case toggle(Bool)           // A switches it
    case button(String)         // A runs an action
    case choice(String)         // A steps through the values
    case status(String, symbol: String)
}

/// One row of a settings page (Settings, Game settings, Runtimes): an icon tile,
/// a title with up to two lines of detail each, and the accessory.
struct SettingRow: View {
    let symbol: String
    let title: String
    var detail: [String] = []
    var accessory: SettingAccessory = .none
    var destructive = false
    var highlighted = false
    /// A (?) after the title that explains the row when the pointer rests on it.
    var help: String?
    let scale: CGFloat

    static let radius: CGFloat = 12

    var body: some View {
        let s = scale
        HStack(spacing: 20 * s) {
            RoundedRectangle(cornerRadius: 10 * s)
                .fill(destructive ? Theme.buttonB.opacity(0.18) : (highlighted ? Theme.textPrimary : Theme.tileFocused))
                .frame(width: 46 * s, height: 46 * s)
                .overlay {
                    Image(systemName: symbol)
                        .font(.system(size: 21 * s, weight: .medium))
                        .foregroundStyle(destructive ? Theme.buttonB : (highlighted ? Theme.background : Theme.textPrimary))
                }
            VStack(alignment: .leading, spacing: 4 * s) {
                HStack(spacing: 8 * s) {
                    Text(title)
                        .font(.system(size: 22 * s, weight: .semibold))
                        .foregroundStyle(destructive ? Theme.buttonB : Theme.textPrimary)
                        .lineLimit(1)
                    if let help {
                        Image(systemName: "questionmark.circle")
                            .font(.system(size: 17 * s, weight: .medium))
                            .foregroundStyle(Theme.textSecondary)
                            .contentShape(Rectangle())
                            .help(help)
                            .accessibilityLabel(help)
                    }
                }
                ForEach(detail, id: \.self) { line in
                    Text(line)
                        .font(.system(size: 17 * s))
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(2)
                        .truncationMode(.middle)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 16 * s)
            accessoryView(s)
        }
        .padding(.horizontal, 20 * s)
        .padding(.vertical, 14 * s)
        .frame(minHeight: 80 * s)
        .fixedSize(horizontal: false, vertical: true)  // Never squeezed: three-line rows keep their height.
        .background(Theme.tile, in: RoundedRectangle(cornerRadius: Self.radius * s))
    }

    @ViewBuilder
    private func accessoryView(_ s: CGFloat) -> some View {
        switch accessory {
        case .none:
            EmptyView()
        case .toggle(let on):
            SwitchView(on: on, scale: s)
        case .button(let label):
            Text(label)
                .font(.system(size: 17 * s, weight: .semibold))
                .foregroundStyle(destructive ? Theme.buttonB : Theme.textPrimary)
                .padding(.horizontal, 18 * s)
                .padding(.vertical, 9 * s)
                .background(Theme.tileFocused, in: Capsule())
                .fixedSize()
        case .choice(let value):
            HStack(spacing: 8 * s) {
                Text(value)
                    .font(.system(size: 17 * s, weight: .medium))
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 13 * s, weight: .semibold))
            }
            .foregroundStyle(Theme.textSecondary)
            .fixedSize()
        case .status(let label, let symbol):
            Label(label, systemImage: symbol)
                .font(.system(size: 17 * s, weight: .semibold))
                .foregroundStyle(Theme.textPrimary)
                .fixedSize()
        }
    }
}

/// An on/off switch. The row handles A and the click.
struct SwitchView: View {
    let on: Bool
    let scale: CGFloat

    var body: some View {
        let s = scale
        Capsule()
            .fill(on ? Theme.textPrimary : Theme.tileFocused)
            .frame(width: 58 * s, height: 34 * s)
            .overlay(alignment: on ? .trailing : .leading) {
                Circle()
                    .fill(on ? Theme.background : Theme.textPrimary)
                    .frame(width: 26 * s, height: 26 * s)
                    .padding(4 * s)
            }
            .animation(.easeOut(duration: 0.15), value: on)
    }
}

/// The focus of a list row: the row lights up in place, with a white border drawn
/// inside its edge. Nothing grows, so the rows stay aligned with the page.
struct RowFocus: ViewModifier {
    let focused: Bool
    let scale: CGFloat
    var radius: CGFloat = SettingRow.radius

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius * scale)
        content
            .overlay {
                if focused {
                    shape.fill(Color.white.opacity(0.07))
                    shape.strokeBorder(Theme.textPrimary, lineWidth: 2.5 * scale)
                }
            }
            .animation(.easeOut(duration: 0.12), value: focused)
    }
}

extension View {
    func rowFocus(_ focused: Bool, scale: CGFloat, radius: CGFloat = SettingRow.radius) -> some View {
        modifier(RowFocus(focused: focused, scale: scale, radius: radius))
    }
}
