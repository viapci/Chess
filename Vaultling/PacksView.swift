import SwiftUI

struct PacksView: View {
    @EnvironmentObject private var store: GameStore
    @State private var session: OpeningSession?
    @State private var showAd = false

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground()
                ScrollView {
                    VStack(spacing: 16) {
                        earnBanner
                        ForEach(PackType.all) { pack in
                            PackRow(pack: pack) {
                                if let cards = store.open(pack) {
                                    session = OpeningSession(pack: pack, cards: cards)
                                }
                            }
                        }
                        Text("Vaultling uses virtual coins only. Coins have no cash value and can't be withdrawn.")
                            .font(.caption2).foregroundStyle(.secondary)
                            .multilineTextAlignment(.center).padding(.top, 8)
                    }
                    .padding()
                }
            }
            .navigationTitle("Packs")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) { CoinPill() }
            }
            .fullScreenCover(item: $session) { s in PackOpeningView(session: s) }
            .fullScreenCover(isPresented: $showAd) { AdRewardView() }
        }
    }

    private var earnBanner: some View {
        Button { showAd = true } label: {
            HStack(spacing: 12) {
                Image(systemName: "play.rectangle.fill").font(.title)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Free coins").font(.headline)
                    Text("Watch a short ad · +\(AdConfig.reward) coins").font(.caption)
                }
                Spacer()
                Image(systemName: "chevron.right")
            }
            .foregroundStyle(Theme.gold)
            .padding()
            .background(RoundedRectangle(cornerRadius: 20).fill(Theme.gold.opacity(0.14)))
            .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(Theme.gold.opacity(0.5)))
        }
        .buttonStyle(.plain)
    }
}

struct PackRow: View {
    @EnvironmentObject private var store: GameStore
    let pack: PackType
    let onOpen: () -> Void
    @State private var showOdds = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(LinearGradient(colors: pack.colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                    Image(systemName: pack.symbol).font(.system(size: 34)).foregroundStyle(.white)
                }
                .frame(width: 78, height: 104)
                .shadow(color: pack.colors[0].opacity(0.6), radius: 12)

                VStack(alignment: .leading, spacing: 4) {
                    Text(pack.name).font(.title3.bold())
                    Text(pack.tagline).font(.footnote).foregroundStyle(.secondary)
                    Text("\(pack.cardCount) cards").font(.footnote.weight(.semibold))
                }
                Spacer()
            }

            Button(action: onOpen) {
                if store.canAfford(pack) {
                    Text("Open · \(pack.price) coins")
                } else {
                    Text("Need \(pack.price - store.coins) more coins")
                }
            }
            .buttonStyle(GoldButtonStyle())
            .disabled(!store.canAfford(pack))

            DisclosureGroup("Odds per card", isExpanded: $showOdds) {
                VStack(spacing: 6) {
                    ForEach(Rarity.allCases.reversed(), id: \.self) { r in
                        HStack {
                            Text(r.title).foregroundStyle(r.color)
                            Spacer()
                            Text(String(format: "%.1f%%", pack.chance(r))).monospacedDigit()
                        }
                        .font(.footnote)
                    }
                }
                .padding(.top, 6)
            }
            .font(.footnote)
            .tint(.secondary)
        }
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22))
    }
}
