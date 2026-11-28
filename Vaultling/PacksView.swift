import SwiftUI

struct PacksView: View {
    @EnvironmentObject private var store: GameStore
    @State private var session: OpeningSession?
    @State private var showAd = false
    @State private var appeared = false
    @State private var pulse = false

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground()
                ScrollView {
                    VStack(spacing: 18) {
                        hero
                        earnBanner
                        ForEach(Array(PackType.all.enumerated()), id: \.element.id) { i, pack in
                            PackRow(pack: pack) {
                                if let cards = store.open(pack) {
                                    session = OpeningSession(pack: pack, cards: cards)
                                }
                            }
                            .opacity(appeared ? 1 : 0)
                            .offset(y: appeared ? 0 : 40)
                            .animation(.spring(response: 0.6, dampingFraction: 0.8)
                                .delay(0.15 + Double(i) * 0.12), value: appeared)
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
            .onAppear {
                appeared = true
                pulse = true
            }
        }
    }

    private var hero: some View {
        VStack(spacing: 6) {
            Text("OPEN  ·  COLLECT  ·  PLAY")
                .font(.system(size: 13, weight: .heavy, design: .rounded))
                .tracking(3)
                .foregroundStyle(Theme.cyan)
            Text("Crack a pack")
                .font(.system(size: 34, weight: .heavy, design: .rounded))
                .foregroundStyle(LinearGradient(colors: [.white, Theme.cyan, Theme.violet],
                                                startPoint: .leading, endPoint: .trailing))
                .shadow(color: Theme.violet.opacity(0.8), radius: 14)
        }
        .padding(.top, 4)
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
            .shadow(color: Theme.gold.opacity(pulse ? 0.5 : 0.1), radius: pulse ? 16 : 4)
            .animation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true), value: pulse)
        }
        .buttonStyle(.plain)
    }
}

struct PackRow: View {
    @EnvironmentObject private var store: GameStore
    let pack: PackType
    let onOpen: () -> Void
    @State private var showOdds = false
    @State private var bob = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 16) {
                PackFace(pack: pack)
                    .frame(width: 84, height: 120)
                    .shadow(color: pack.colors[0].opacity(0.7), radius: 16)
                    .rotationEffect(.degrees(bob ? 3 : -3))
                    .offset(y: bob ? -4 : 4)
                    .onAppear {
                        withAnimation(.easeInOut(duration: 2.4).repeatForever(autoreverses: true)) { bob = true }
                    }

                VStack(alignment: .leading, spacing: 4) {
                    Text(pack.name).font(.system(.title3, design: .rounded).weight(.heavy))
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
                            Text(r.styleName).foregroundStyle(r.color)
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
        .glass(24)
    }
}
