import SwiftUI

extension Color {
    init(hex: UInt32) { self.init(red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255) }
    static let wkCream      = Color(hex: 0xF5EBDD) // window/panel background, header bar
    static let wkCoral      = Color(hex: 0xF2765E) // accent FILL only: key cap, CUT badge, destructive button, image tile
    static let wkNavy       = Color(hex: 0x315B8C) // selected row, toggle ON, primary button, file tile
    static let wkBrown      = Color(hex: 0x413333) // text, outlines, shadows, active chip/tab
    static let wkInk        = Color(hex: 0x2B2121) // text ON coral
    static let wkMuted      = Color(hex: 0x6B5A55) // secondary text on cream
    static let wkCreamDark  = Color(hex: 0xEADCC8) // footer bars, sidebar, text tile, toggle OFF
    static let wkCreamLight = Color(hex: 0xFBF5EC) // inputs, list boxes, link tile
    static let wkNavySub    = Color(hex: 0xC9D6E6) // secondary text on a navy row
}

extension Font {
    static func wkDisplay(_ size: CGFloat) -> Font { .custom("Fraunces", size: size).weight(.heavy) }
    static func wkUI(_ size: CGFloat, _ w: Font.Weight = .regular) -> Font { .custom("IBM Plex Sans", size: size).weight(w) }
    static func wkMono(_ size: CGFloat, _ w: Font.Weight = .medium) -> Font { .custom("IBM Plex Mono", size: size).weight(w) }
}

/// Cream card, 2 pt brown outline, hard offset shadow. The hosting window must be `shadow` pt larger than the card.
struct RetroCard: ViewModifier {
    var radius: CGFloat = 12, shadow: CGFloat = 8, fill: Color = .wkCream
    func body(content: Content) -> some View {
        content
            .background(RoundedRectangle(cornerRadius: radius).fill(fill))
            .overlay(RoundedRectangle(cornerRadius: radius).strokeBorder(Color.wkBrown, lineWidth: 2))
            .clipShape(RoundedRectangle(cornerRadius: radius))
            .background(RoundedRectangle(cornerRadius: radius).fill(Color.wkBrown).offset(x: shadow, y: shadow))
    }
}

struct KeyCap: View {
    let text: String
    var fill: Color = .clear
    var color: Color = .wkBrown
    init(_ text: String, fill: Color = .clear, color: Color = .wkBrown) { self.text = text; self.fill = fill; self.color = color }
    var body: some View {
        Text(text)
            .font(.wkMono(12, .semibold))
            .foregroundStyle(color)
            .padding(.horizontal, 7).padding(.vertical, 2)
            .background(RoundedRectangle(cornerRadius: 6).fill(fill))
            .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(color, lineWidth: 2))
    }
}

struct DashedDivider: View {
    var body: some View {
        GeometryReader { g in
            Path { p in p.move(to: CGPoint(x: 0, y: 1)); p.addLine(to: CGPoint(x: g.size.width, y: 1)) }
                .stroke(Color.wkBrown, style: StrokeStyle(lineWidth: 2, dash: [5, 4]))
        }
        .frame(height: 2)
    }
}

struct RetroToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            ZStack(alignment: configuration.isOn ? .trailing : .leading) {
                Capsule().fill(configuration.isOn ? Color.wkNavy : Color.wkCreamDark)
                Circle().fill(Color.wkCream)
                    .overlay(Circle().strokeBorder(Color.wkBrown, lineWidth: 2))
                    .frame(width: 18, height: 18).padding(.horizontal, 4)
            }
            .frame(width: 50, height: 28)
            .overlay(Capsule().strokeBorder(Color.wkBrown, lineWidth: 2))
        }
        .buttonStyle(.plain)
        .accessibilityValue(configuration.isOn ? "On" : "Off")
    }
}

struct RetroButtonStyle: ButtonStyle {
    var fill: Color, text: Color
    var height: CGFloat = 36
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.wkUI(14, .semibold)).foregroundStyle(text)
            .padding(.horizontal, 16).frame(height: height)
            .modifier(RetroCard(radius: 8, shadow: 3, fill: fill))
            .offset(x: configuration.isPressed ? 2 : 0, y: configuration.isPressed ? 2 : 0)
            .padding(.trailing, 3).padding(.bottom, 3)
    }
}

/// The retro look is light-only, even in macOS dark mode.
extension View {
    func wkWindowRoot() -> some View { preferredColorScheme(.light) }
}
