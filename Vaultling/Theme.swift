import SwiftUI

enum Theme {
    static let gold = Color(red: 1.0, green: 0.8, blue: 0.3)
    static let goldGradient = LinearGradient(
        colors: [Color(red: 1.0, green: 0.86, blue: 0.42), Color(red: 0.95, green: 0.64, blue: 0.2)],
        startPoint: .top, endPoint: .bottom)
    static let violet = Color(red: 0.55, green: 0.32, blue: 1.0)
    static let azure = Color(red: 0.25, green: 0.52, blue: 1.0)
    static let cyan = Color(red: 0.35, green: 0.85, blue: 1.0)
    static let magenta = Color(red: 0.9, green: 0.35, blue: 0.95)
    static let glowGradient = LinearGradient(
        colors: [Color(red: 0.55, green: 0.32, blue: 1.0), Color(red: 0.25, green: 0.52, blue: 1.0)],
        startPoint: .topLeading, endPoint: .bottomTrailing)
    static let background = LinearGradient(
        colors: [Color(red: 0.03, green: 0.02, blue: 0.12),
                 Color(red: 0.10, green: 0.04, blue: 0.28),
                 Color(red: 0.03, green: 0.07, blue: 0.26)],
        startPoint: .top, endPoint: .bottom)
}

func rgb(_ r: Double, _ g: Double, _ b: Double) -> Color {
    Color(red: r, green: g, blue: b)
}

/// Deterministic pseudo-random number in 0..<1.
func hash01(_ i: Int, _ salt: Int) -> Double {
    let x = sin(Double(i &* 127 &+ salt &* 311) * 12.9898) * 43758.5453
    return x - floor(x)
}

/// Animated space background used by every screen.
struct SpaceBackground: View {
    var body: some View {
        ZStack {
            Theme.background
            TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { tl in
                let t = tl.date.timeIntervalSinceReferenceDate
                ZStack {
                    nebula(Theme.violet, x: sin(t * 0.07) * 90 - 60, y: cos(t * 0.05) * 80 - 180, size: 520, opacity: 0.45)
                    nebula(Theme.azure, x: cos(t * 0.06) * 100 + 90, y: sin(t * 0.08) * 90 + 120, size: 560, opacity: 0.40)
                    nebula(Theme.magenta, x: sin(t * 0.04 + 2) * 80, y: cos(t * 0.06 + 1) * 120 + 300, size: 420, opacity: 0.22)
                    Canvas { ctx, size in
                        let w = Double(size.width)
                        let h = Double(size.height)
                        for i in 0..<110 {
                            let speed = 2 + hash01(i, 3) * 7
                            var y = hash01(i, 2) * h + t * speed
                            y = y.truncatingRemainder(dividingBy: h)
                            let x = hash01(i, 1) * w
                            let r = 0.5 + hash01(i, 4) * 1.4
                            let tw = 0.5 + 0.5 * sin(t * (0.7 + hash01(i, 5) * 2.2) + hash01(i, 6) * 6.28)
                            let base: Color = (i % 5 == 0) ? Theme.cyan : Color.white
                            let color = base.opacity(0.2 + 0.8 * tw)
                            ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                                     with: .color(color))
                            if i % 14 == 0 {
                                var p = Path()
                                p.move(to: CGPoint(x: x - r * 4, y: y))
                                p.addLine(to: CGPoint(x: x + r * 4, y: y))
                                p.move(to: CGPoint(x: x, y: y - r * 4))
                                p.addLine(to: CGPoint(x: x, y: y + r * 4))
                                ctx.stroke(p, with: .color(color), lineWidth: 1)
                            }
                        }
                    }
                }
            }
        }
        .ignoresSafeArea()
    }

    private func nebula(_ c: Color, x: Double, y: Double, size: Double, opacity: Double) -> some View {
        Circle()
            .fill(RadialGradient(colors: [c.opacity(opacity), .clear], center: .center,
                                 startRadius: 0, endRadius: CGFloat(size / 2)))
            .frame(width: CGFloat(size), height: CGFloat(size))
            .offset(x: CGFloat(x), y: CGFloat(y))
    }
}

struct AppBackground: View {
    var body: some View { SpaceBackground() }
}

extension View {
    /// Frosted glass card.
    func glass(_ radius: CGFloat = 22) -> some View {
        self
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(LinearGradient(colors: [.white.opacity(0.35), .white.opacity(0.05)],
                                                 startPoint: .topLeading, endPoint: .bottomTrailing),
                                  lineWidth: 1))
    }
}

/// Main button style (name kept from the earlier gold version).
struct GoldButtonStyle: ButtonStyle {
    func makeBody(configuration: ButtonStyleConfiguration) -> some View {
        GoldButtonBody(configuration: configuration)
    }
}

struct GoldButtonBody: View {
    let configuration: ButtonStyleConfiguration
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        configuration.label
            .font(.system(.headline, design: .rounded).weight(.bold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Capsule().fill(Theme.glowGradient))
            .overlay(Capsule().strokeBorder(
                LinearGradient(colors: [.white.opacity(0.55), .white.opacity(0.05)],
                               startPoint: .top, endPoint: .bottom), lineWidth: 1))
            .shadow(color: Theme.violet.opacity(isEnabled ? 0.6 : 0), radius: 14, y: 4)
            .opacity(isEnabled ? 1 : 0.4)
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}
