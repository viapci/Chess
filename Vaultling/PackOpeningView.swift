import SwiftUI
import UIKit

struct PackOpeningView: View {
    let session: OpeningSession
    @Environment(\.dismiss) private var dismiss
    @State private var index = 0
    @State private var flipped = false
    @State private var showSummary = false

    private var current: PulledCard { session.cards[index] }

    var body: some View {
        ZStack {
            AppBackground()
            if showSummary { summary } else { reveal }
        }
    }

    // MARK: Reveal

    private var reveal: some View {
        VStack(spacing: 20) {
            HStack {
                Text("\(index + 1) / \(session.cards.count)")
                    .font(.headline).foregroundStyle(.secondary)
                Spacer()
                Button("Skip") { withAnimation { showSummary = true } }
                    .foregroundStyle(Theme.gold)
            }
            .padding(.horizontal)

            Spacer()

            ZStack {
                if flipped {
                    Circle()
                        .fill(RadialGradient(colors: [current.card.rarity.color.opacity(0.6), .clear],
                                             center: .center, startRadius: 10, endRadius: 220))
                        .frame(width: 440, height: 440)
                        .transition(.opacity)
                }
                FlipView(angle: flipped ? 180 : 0,
                         front: CardFace(card: current.card),
                         back: CardBack())
                    .frame(width: 250)
                    .shadow(color: flipped ? current.card.rarity.color.opacity(0.8) : .clear, radius: 24)
            }
            .id(index)
            .transition(.asymmetric(
                insertion: .move(edge: .trailing).combined(with: .opacity),
                removal: .move(edge: .leading).combined(with: .opacity)))

            VStack(spacing: 6) {
                if flipped {
                    Text(current.card.name).font(.title.bold())
                    Text(current.card.rarity.title.uppercased())
                        .font(.subheadline.weight(.heavy))
                        .foregroundStyle(current.card.rarity.color)
                    if current.isNew {
                        Text("NEW!")
                            .font(.caption.weight(.heavy)).foregroundStyle(.black)
                            .padding(.horizontal, 10).padding(.vertical, 4)
                            .background(Capsule().fill(Theme.goldGradient))
                    }
                } else {
                    Text("Tap to reveal").font(.headline).foregroundStyle(.secondary)
                }
            }
            .frame(height: 80)

            Spacer()
            Text(flipped ? "Tap for next" : " ").font(.footnote).foregroundStyle(.secondary)
        }
        .padding(.vertical)
        .contentShape(Rectangle())
        .onTapGesture { advance() }
    }

    private func advance() {
        if !flipped {
            withAnimation(.easeInOut(duration: 0.6)) { flipped = true }
            haptic(current.card.rarity)
        } else if index < session.cards.count - 1 {
            withAnimation(.easeInOut(duration: 0.35)) {
                index += 1
                flipped = false
            }
        } else {
            withAnimation { showSummary = true }
        }
    }

    private func haptic(_ r: Rarity) {
        let style: UIImpactFeedbackGenerator.FeedbackStyle =
            r >= .epic ? .heavy : (r >= .rare ? .medium : .light)
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }

    // MARK: Summary

    private var summary: some View {
        VStack(spacing: 12) {
            Text("Pack opened!").font(.title.bold()).padding(.top, 24)
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 12)], spacing: 12) {
                    ForEach(session.cards) { p in
                        CardFace(card: p.card)
                            .overlay(alignment: .topTrailing) {
                                if p.isNew {
                                    Text("NEW")
                                        .font(.system(size: 9, weight: .heavy)).foregroundStyle(.black)
                                        .padding(.horizontal, 6).padding(.vertical, 3)
                                        .background(Capsule().fill(Theme.goldGradient))
                                        .offset(x: 4, y: -4)
                                }
                            }
                    }
                }
                .padding()
            }
            Button("Done") { dismiss() }
                .buttonStyle(GoldButtonStyle())
                .padding(.horizontal, 24).padding(.bottom, 16)
        }
    }
}
