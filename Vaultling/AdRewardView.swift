import SwiftUI

enum AdConfig {
    static let duration = 5     // seconds (placeholder)
    static let reward = 100     // virtual coins
}

/// Placeholder rewarded ad. Replace the body of `adSlot` with a real
/// rewarded-ad SDK (e.g. Google AdMob) and call `store.earn` on its reward callback.
struct AdRewardView: View {
    @EnvironmentObject private var store: GameStore
    @Environment(\.dismiss) private var dismiss
    @State private var remaining = AdConfig.duration
    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var done: Bool { remaining <= 0 }
    private var progress: CGFloat {
        CGFloat(AdConfig.duration - remaining) / CGFloat(AdConfig.duration)
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 28) {
                Text("AD")
                    .font(.caption.weight(.heavy))
                    .padding(.horizontal, 10).padding(.vertical, 4)
                    .background(Capsule().fill(.white.opacity(0.15)))
                Spacer()
                adSlot
                ZStack {
                    Circle().stroke(.white.opacity(0.15), lineWidth: 8)
                    Circle().trim(from: 0, to: progress)
                        .stroke(Theme.gold, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .animation(.linear(duration: 1), value: remaining)
                    Text(done ? "✓" : "\(remaining)")
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                }
                .frame(width: 96, height: 96)
                Spacer()
                Button {
                    store.earn(AdConfig.reward)
                    dismiss()
                } label: {
                    Text("Claim +\(AdConfig.reward) coins")
                }
                .buttonStyle(GoldButtonStyle())
                .disabled(!done)
            }
            .padding(24)
        }
        .onReceive(ticker) { _ in
            if remaining > 0 { remaining -= 1 }
        }
        .interactiveDismissDisabled(!done)
    }

    private var adSlot: some View {
        RoundedRectangle(cornerRadius: 20)
            .fill(Color.white.opacity(0.08))
            .overlay(
                VStack(spacing: 8) {
                    Image(systemName: "play.rectangle.fill").font(.largeTitle)
                    Text("Ad placeholder").font(.headline)
                    Text("\(AdConfig.duration)-second stand-in for a rewarded ad")
                        .font(.caption).foregroundStyle(.secondary)
                }
            )
            .frame(height: 220)
    }
}
