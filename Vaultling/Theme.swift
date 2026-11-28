import SwiftUI

enum Theme {
    static let gold = Color(red: 1.0, green: 0.8, blue: 0.3)
    static let goldGradient = LinearGradient(
        colors: [Color(red: 1.0, green: 0.86, blue: 0.42), Color(red: 0.95, green: 0.64, blue: 0.2)],
        startPoint: .top, endPoint: .bottom)
    static let background = LinearGradient(
        colors: [Color(red: 0.06, green: 0.04, blue: 0.15), Color(red: 0.14, green: 0.06, blue: 0.28)],
        startPoint: .top, endPoint: .bottom)
}

struct AppBackground: View {
    var body: some View { Theme.background.ignoresSafeArea() }
}

struct GoldButtonStyle: ButtonStyle {
    func makeBody(configuration: ButtonStyleConfiguration) -> some View {
        Body(configuration: configuration)
    }

    private struct Body: View {
        let configuration: ButtonStyleConfiguration
        @Environment(\.isEnabled) private var isEnabled

        var body: some View {
            configuration.label
                .font(.headline)
                .foregroundStyle(.black)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(Capsule().fill(Theme.goldGradient))
                .opacity(isEnabled ? 1 : 0.35)
                .scaleEffect(configuration.isPressed ? 0.97 : 1)
        }
    }
}

func rgb(_ r: Double, _ g: Double, _ b: Double) -> Color {
    Color(red: r, green: g, blue: b)
}
