import SwiftUI

/// Tokens from the build spec's visual system.
struct Theme {
    var bg: Color
    var fg: Color
    var muted: Color
    var faint: Color
    var accent: Color
    var buttonFill: Color
    var buttonText: Color
    var glass: Color
    var dark: Bool

    static let dark = Theme(
        bg: Color(hex: 0x0D0D0F), fg: Color(hex: 0xF4F4F2), muted: Color(hex: 0x8F8F98),
        faint: Color.white.opacity(0.14), accent: Color(hex: 0xD4FF3A),
        buttonFill: Color(hex: 0xD4FF3A), buttonText: Color(hex: 0x0D0D0F),
        glass: Color(red: 10 / 255, green: 10 / 255, blue: 12 / 255).opacity(0.55), dark: true)

    static let light = Theme(
        bg: Color(hex: 0xF6F6F3), fg: Color(hex: 0x0D0D0F), muted: Color(hex: 0x6E6E76),
        faint: Color.black.opacity(0.10), accent: Color(hex: 0x8CC800),
        buttonFill: Color(hex: 0x0D0D0F), buttonText: Color(hex: 0xD4FF3A),
        glass: Color.white.opacity(0.6), dark: false)

    static func of(_ scheme: ColorScheme) -> Theme { scheme == .dark ? .dark : .light }

    static let heatOrange = Color(hex: 0xFF4A12)
    static let heatAmber = Color(hex: 0xFFD23A)
    static let heatViolet = Color(hex: 0xB44BFF)
    static let lime = Color(hex: 0xD4FF3A)
}

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}

extension Font {
    /// Big numbers: Geist Light with tabular figures, falling back to SF Pro Light.
    static func number(_ size: CGFloat) -> Font {
        Font.custom("Geist-Light", size: size).monospacedDigit()
    }
}

/// The heat glow behind the Thermal style. Grows with the session.
struct ThermalBackground: View {
    var progress: Double
    var theme: Theme

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            let o = 0.35 + 0.65 * progress
            ZStack {
                theme.bg
                Circle().fill(Theme.heatViolet).frame(width: w * 0.9).position(x: w * 0.95, y: h * 0.05).blur(radius: w * 0.22).opacity(o * 0.8)
                Circle().fill(Theme.heatOrange).frame(width: w * 0.8).position(x: w * 0.85, y: h * 0.95).blur(radius: w * 0.2).opacity(o)
                Circle().fill(Theme.heatAmber).frame(width: w * 0.45).position(x: w * 0.7, y: h * 1.0).blur(radius: w * 0.16).opacity(o * 0.85)
            }
        }
    }
}

/// Thin lime line with a glowing end dot: sets done out of total.
struct GlowLine: View {
    var progress: Double
    var theme: Theme
    var height: CGFloat = 3

    var body: some View {
        GeometryReader { geo in
            let x = max(height, geo.size.width * progress)
            ZStack(alignment: .leading) {
                Capsule().fill(theme.faint).frame(height: height)
                Capsule().fill(theme.accent).frame(width: x, height: height)
                    .shadow(color: theme.accent.opacity(0.7), radius: 4)
                Circle().fill(theme.accent).frame(width: height * 2.6, height: height * 2.6)
                    .shadow(color: theme.accent, radius: 5)
                    .offset(x: x - height * 1.3)
            }
            .frame(maxHeight: .infinity)
        }
        .frame(height: height * 2.6)
    }
}

/// One column per exercise, one dot per set. Lit dots are done.
struct DotMatrix: View {
    var plan: DayPlan
    var session: Session?
    var current: String?
    var theme: Theme
    var dot: CGFloat = 6
    var gap: CGFloat = 4

    var body: some View {
        HStack(alignment: .bottom, spacing: gap + 2) {
            ForEach(plan.exercises) { ex in
                let done = session?.done(ex.id) ?? 0
                VStack(spacing: gap) {
                    ForEach((0..<ex.sets).reversed(), id: \.self) { i in
                        Circle()
                            .fill(i < done ? theme.accent : (ex.id == current && i == done ? theme.fg.opacity(0.55) : theme.faint))
                            .frame(width: dot, height: dot)
                            .shadow(color: i < done ? theme.accent.opacity(0.8) : .clear, radius: 3)
                    }
                }
            }
        }
    }
}

/// 14-day streak, oldest first.
struct StreakDots: View {
    var streak: [Bool]
    var theme: Theme
    var dot: CGFloat = 6

    var body: some View {
        HStack(spacing: dot * 0.7) {
            ForEach(Array(streak.enumerated()), id: \.offset) { i, on in
                Circle()
                    .fill(on ? theme.accent : theme.faint)
                    .frame(width: dot, height: dot)
                    .overlay(i == streak.count - 1 ? Circle().stroke(theme.fg.opacity(0.6), lineWidth: 1).padding(-2) : nil)
            }
        }
    }
}
