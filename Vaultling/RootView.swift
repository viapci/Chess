import SwiftUI

struct RootView: View {
    var body: some View {
        TabView {
            PacksView()
                .tabItem { Label("Packs", systemImage: "shippingbox.fill") }
            CollectionView()
                .tabItem { Label("Collection", systemImage: "square.grid.2x2.fill") }
        }
        .tint(Theme.gold)
    }
}

struct CoinPill: View {
    @EnvironmentObject private var store: GameStore
    @State private var showAd = false

    var body: some View {
        Button { showAd = true } label: {
            HStack(spacing: 6) {
                Image(systemName: "dollarsign.circle.fill").foregroundStyle(Theme.gold)
                Text("\(store.coins)")
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                Image(systemName: "plus.circle.fill").foregroundStyle(.green)
            }
            .padding(.horizontal, 10).padding(.vertical, 6)
            .background(Capsule().fill(.white.opacity(0.1)))
        }
        .buttonStyle(.plain)
        .animation(.default, value: store.coins)
        .fullScreenCover(isPresented: $showAd) { AdRewardView() }
    }
}
