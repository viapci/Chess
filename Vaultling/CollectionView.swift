import SwiftUI

struct CollectionView: View {
    @EnvironmentObject private var store: GameStore
    @State private var filter: Rarity?
    @State private var selected: CardDef?
    private let columns = [GridItem(.adaptive(minimum: 100), spacing: 12)]

    private var cards: [CardDef] {
        Catalog.all
            .filter { filter == nil || $0.rarity == filter }
            .sorted { $0.rarity != $1.rarity ? $0.rarity > $1.rarity : $0.id < $1.id }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground()
                ScrollView {
                    VStack(spacing: 14) {
                        header
                        filterChips
                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach(cards) { card in
                                cell(card)
                            }
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("Collection")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) { CoinPill() }
            }
            .sheet(item: $selected) { card in CardDetailView(card: card) }
        }
    }

    private var header: some View {
        VStack(spacing: 10) {
            HStack {
                Text("\(store.uniqueOwned) / \(Catalog.all.count) discovered")
                    .font(.headline)
                Spacer()
                Text("\(store.packsOpened) packs opened")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            ProgressView(value: Double(store.uniqueOwned), total: Double(Catalog.all.count))
                .tint(Theme.gold)
            if store.totalExtrasValue > 0 {
                Button { store.sellAllExtras() } label: {
                    Text("Sell all duplicates · +\(store.totalExtrasValue) coins")
                }
                .buttonStyle(GoldButtonStyle())
            }
        }
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18))
    }

    private var filterChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip("All", color: .white, active: filter == nil) { filter = nil }
                ForEach(Rarity.allCases, id: \.self) { r in
                    chip(r.title, color: r.color, active: filter == r) { filter = r }
                }
            }
        }
    }

    private func chip(_ title: String, color: Color, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.footnote.weight(.semibold))
                .padding(.horizontal, 12).padding(.vertical, 6)
                .background(Capsule().fill(active ? color.opacity(0.35) : Color.white.opacity(0.07)))
                .overlay(Capsule().strokeBorder(active ? color : .clear))
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func cell(_ card: CardDef) -> some View {
        let n = store.count(of: card)
        if n > 0 {
            Button { selected = card } label: {
                CardFace(card: card)
                    .overlay(alignment: .bottomTrailing) {
                        if n > 1 {
                            Text("×\(n)")
                                .font(.caption.weight(.heavy)).foregroundStyle(.black)
                                .padding(.horizontal, 7).padding(.vertical, 3)
                                .background(Capsule().fill(Theme.goldGradient))
                                .padding(6)
                        }
                    }
            }
            .buttonStyle(.plain)
        } else {
            LockedCard(piece: card.piece)
        }
    }
}

struct CardDetailView: View {
    let card: CardDef
    @EnvironmentObject private var store: GameStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            AppBackground()
            VStack(spacing: 18) {
                Spacer()
                CardFace(card: card)
                    .frame(width: 260)
                    .shadow(color: card.rarity.color.opacity(0.7), radius: 24)
                Text("Owned: \(store.count(of: card))").font(.headline)
                Spacer()
                let extras = store.extras(of: card)
                Button {
                    store.sellExtras(of: card)
                } label: {
                    Text(extras > 0
                         ? "Sell \(extras) duplicate\(extras == 1 ? "" : "s") · +\(extras * card.rarity.sellValue) coins"
                         : "No duplicates to sell")
                }
                .buttonStyle(GoldButtonStyle())
                .disabled(extras == 0)
                Button("Close") { dismiss() }.foregroundStyle(.secondary)
            }
            .padding(24)
        }
        .presentationDetents([.large])
    }
}
