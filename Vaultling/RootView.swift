import SwiftUI
import UIKit

struct RootView: View {
    @EnvironmentObject private var store: GameStore
    @StateObject private var chess = ChessGame()
    @State private var tab = 0

    var body: some View {
        ZStack {
            switch tab {
            case 0:
                PacksView().transition(.opacity)
            case 1:
                ChessView().transition(.opacity)
            default:
                CollectionView().transition(.opacity)
            }
        }
        .environmentObject(chess)
        .animation(.easeInOut(duration: 0.25), value: tab)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            FloatingTabBar(selection: $tab)
        }
        .onAppear {
            chess.onFinish = { win, coins in
                store.finishChess(win: win, reward: coins)
            }
        }
    }
}

struct FloatingTabBar: View {
    @Binding var selection: Int
    @Namespace private var ns

    private let items: [(String, String)] = [
        ("Packs", "shippingbox.fill"),
        ("Play", "crown.fill"),
        ("Collection", "square.grid.2x2.fill"),
    ]

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<items.count, id: \.self) { i in
                Button {
                    UISelectionFeedbackGenerator().selectionChanged()
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) { selection = i }
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: items[i].1)
                            .font(.system(size: 20, weight: .semibold))
                            .scaleEffect(selection == i ? 1.15 : 1)
                        Text(items[i].0)
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                    }
                    .foregroundStyle(selection == i ? Color.white : Color.white.opacity(0.55))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background {
                        if selection == i {
                            Capsule()
                                .fill(Theme.glowGradient)
                                .shadow(color: Theme.violet.opacity(0.7), radius: 10)
                                .matchedGeometryEffect(id: "tabHighlight", in: ns)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(6)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().strokeBorder(Color.white.opacity(0.15)))
        .padding(.horizontal, 28)
        .padding(.bottom, 4)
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
                Image(systemName: "plus.circle.fill").foregroundStyle(Theme.cyan)
            }
            .padding(.horizontal, 10).padding(.vertical, 6)
            .background(Capsule().fill(.white.opacity(0.12)))
            .overlay(Capsule().strokeBorder(Color.white.opacity(0.2)))
        }
        .buttonStyle(.plain)
        .animation(.default, value: store.coins)
        .fullScreenCover(isPresented: $showAd) { AdRewardView() }
    }
}
