import SwiftUI

enum SlmTheme: String, CaseIterable, Identifiable {
    static let storageKey = "appearance.theme"

    case light, dark, violet

    var id: String { rawValue }
    var colorScheme: ColorScheme { self == .light ? .light : .dark }

    var title: LocalizedStringKey {
        switch self {
        case .light: "Светлая"
        case .dark: "Тёмная"
        case .violet: "Фиолетовая"
        }
    }

    var symbol: String {
        switch self {
        case .light: "sun.max"
        case .dark: "moon"
        case .violet: "sparkles"
        }
    }

    var palette: SlmPalette {
        switch self {
        case .light: .light
        case .dark: .dark
        case .violet: .violet
        }
    }
}

struct SlmPalette {
    var ink: Color
    var card: Color
    var card2: Color
    var line: Color
    var tint: Color
    var accent: Color
    var accent2: Color
    var text: Color
    var text2: Color
    var text3: Color
    var ok: Color
    var okBg: Color
    var warn: Color
    var err: Color
    var button: Color
    var glow: Double

    static let light = Self(
        ink: Color(hex: 0xF9F5FC), card: Color(hex: 0xFFFCFF), card2: Color(hex: 0xF7EFFA),
        line: Color(hex: 0xDBC3EA), tint: Color(hex: 0xF3E2F8),
        accent: Color(hex: 0xA112A7), accent2: Color(hex: 0x8B1792),
        text: Color(hex: 0x21142B), text2: Color(hex: 0x57455E), text3: Color(hex: 0x685472),
        ok: Color(hex: 0x087147), okBg: Color(hex: 0xDEF5E7), warn: Color(hex: 0x836019),
        err: Color(hex: 0xA62043), button: Color(hex: 0xBF126B), glow: 0.24
    )

    static let dark = Self(
        ink: Color(hex: 0x0D0D14), card: Color(hex: 0x14141D), card2: Color(hex: 0x201923),
        line: Color(hex: 0x583B55), tint: Color(hex: 0x2F2032),
        accent: Color(hex: 0xEB8BD9), accent2: Color(hex: 0xFFC0F2),
        text: Color(hex: 0xF8F3F8), text2: Color(hex: 0xC5B9C9), text3: Color(hex: 0xA393A7),
        ok: Color(hex: 0x52E3A3), okBg: Color(hex: 0x143427), warn: Color(hex: 0xF7CA6A),
        err: Color(hex: 0xFF859D), button: Color(hex: 0x782268), glow: 0.35
    )

    static let violet = Self(
        ink: Color(hex: 0x190923), card: Color(hex: 0x2B103E), card2: Color(hex: 0x39154C),
        line: Color(hex: 0xB654CE), tint: Color(hex: 0x522063),
        accent: Color(hex: 0xFC82F7), accent2: Color(hex: 0xFFBAFB),
        text: Color(hex: 0xFFF4FF), text2: Color(hex: 0xE2CCE9), text3: Color(hex: 0xC8A6D3),
        ok: Color(hex: 0x65F3A5), okBg: Color(hex: 0x23442F), warn: Color(hex: 0xFFD579),
        err: Color(hex: 0xFFA0B6), button: Color(hex: 0x9910B1), glow: 0.82
    )
}

private struct SlmPaletteKey: EnvironmentKey {
    static let defaultValue = SlmPalette.dark
}

extension EnvironmentValues {
    var slm: SlmPalette {
        get { self[SlmPaletteKey.self] }
        set { self[SlmPaletteKey.self] = newValue }
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}

struct SlmList<Content: View>: View {
    @Environment(\.slm) private var slm
    @ViewBuilder var content: () -> Content

    var body: some View {
        List { content() }
            .scrollContentBackground(.hidden)
            .background(slm.ink)
            .toolbarBackground(slm.ink, for: .navigationBar)
    }
}

struct Hint: View {
    @Environment(\.slm) private var slm
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(LocalizedStringKey(text)).font(.footnote).foregroundStyle(slm.text3)
    }
}

private struct SlmRow: ViewModifier {
    @Environment(\.slm) private var slm
    func body(content: Content) -> some View { content.listRowBackground(slm.card) }
}

private struct SlmPanel: ViewModifier {
    @Environment(\.slm) private var slm
    var radius: CGFloat

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius)
        content
            .background(slm.card, in: shape)
            .overlay { shape.strokeBorder(slm.line, lineWidth: 1).allowsHitTesting(false) }
    }
}

extension View {
    func slmRow() -> some View { modifier(SlmRow()) }
    func slmPanel(radius: CGFloat = 17) -> some View { modifier(SlmPanel(radius: radius)) }
}

struct PowerButton: View {
    @Environment(\.slm) private var slm
    let on: Bool
    let busy: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(slm.accent.opacity(slm.glow * 0.14))
                    .frame(width: 115, height: 115)
                Circle()
                    .fill(RadialGradient(colors: [slm.accent.opacity(slm.glow * 0.55), slm.card2],
                                         center: .center, startRadius: 2, endRadius: 57))
                    .overlay { Circle().strokeBorder(on ? slm.accent : slm.line, lineWidth: 1) }
                    .frame(width: 96, height: 96)
                if busy {
                    ProgressView().tint(slm.accent2)
                } else {
                    Image(systemName: on ? "key.horizontal" : "power")
                        .font(.system(size: 35, weight: .medium))
                        .foregroundStyle(slm.accent2)
                        .shadow(color: slm.accent.opacity(slm.glow), radius: 8)
                }
            }
        }
        .buttonStyle(.plain)
        .disabled(busy)
        .accessibilityLabel(Text(LocalizedStringKey(on ? "Отключить" : "Подключить")))
    }
}

/// Decorative points along a shallow curve. The canvas stays behind the connection controls.
struct NeonLights: View {
    @Environment(\.slm) private var slm
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        Canvas { context, size in
            guard contrast == .standard else { return }
            func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
                CGPoint(x: x * size.width, y: y * size.height)
            }
            var cord = Path()
            cord.move(to: point(0, 0.23))
            cord.addCurve(to: point(0.52, 0.59), control1: point(0.25, 0.05), control2: point(0.28, 0.90))
            cord.addCurve(to: point(1, 0.22), control1: point(0.70, 0.34), control2: point(0.84, 0.05))
            context.stroke(cord, with: .color(slm.accent.opacity(slm.glow * 0.32)), lineWidth: 0.75)
            let bulbs = [point(0.06, 0.24), point(0.19, 0.35), point(0.32, 0.57), point(0.50, 0.61),
                         point(0.65, 0.40), point(0.79, 0.24), point(0.93, 0.17)]
            for center in bulbs {
                let halo = Path(ellipseIn: CGRect(x: center.x - 12, y: center.y - 12, width: 24, height: 24))
                context.fill(halo, with: .radialGradient(
                    Gradient(colors: [slm.accent.opacity(slm.glow * 0.74), .clear]),
                    center: center, startRadius: 0, endRadius: 12))
                let bulb = Path(ellipseIn: CGRect(x: center.x - 1.25, y: center.y - 1.25, width: 2.5, height: 2.5))
                context.fill(bulb, with: .color(slm.accent2.opacity(0.55 + slm.glow * 0.45)))
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}
