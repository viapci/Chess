import SwiftUI
import UIKit

private enum Stage { case sealed, ripping, reveal, summary }

struct PackOpeningView: View {
    let session: OpeningSession
    @Environment(\.dismiss) private var dismiss

    @State private var stage: Stage = .sealed
    @State private var charge: CGFloat = 0
    @State private var torn = false
    @State private var float = false
    @State private var index = 0
    @State private var flipped = false
    @State private var flyAway = false
    @State private var busy = false
    @State private var labelShown = false
    @State private var flash: Double = 0
    @State private var flashColor: Color = .white
    @State private var shake: CGFloat = 0
    @State private var burstStart = Date.distantPast
    @State private var effectStart = Date.distantPast
    @State private var effectRarity: Rarity = .common
    @State private var summaryShown = false

    private var cards: [PulledCard] { session.cards }
    private var current: PulledCard { cards[index] }
    private var packColor: Color { session.pack.colors[0] }

    private var stageColor: Color {
        if stage == .reveal && flipped { return current.card.rarity.color }
        return packColor
    }

    var body: some View {
        ZStack {
            AppBackground()
            RadialGradient(colors: [stageColor.opacity(0.55), .clear], center: .center,
                           startRadius: 10, endRadius: 380)
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 0.5), value: flipped)
                .animation(.easeInOut(duration: 0.5), value: index)
            AmbientSparkles(color: stageColor)

            switch stage {
            case .sealed, .ripping:
                packStage.transition(.opacity.combined(with: .scale(scale: 1.25)))
            case .reveal:
                revealStage.transition(.opacity)
            case .summary:
                summaryStage.transition(.opacity)
            }

            BurstEffect(start: burstStart, colors: [.white, packColor, Theme.gold],
                        count: 60, rays: 14, rings: 2, power: 1.1, duration: 1.6)
                .ignoresSafeArea()
            RarityBurst(rarity: effectRarity, start: effectStart)
                .ignoresSafeArea()
            Rectangle().fill(flashColor).opacity(flash)
                .ignoresSafeArea().allowsHitTesting(false)
        }
        .overlay(alignment: .topTrailing) {
            if stage == .sealed {
                Button { dismiss() } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 30))
                        .foregroundStyle(.white.opacity(0.7))
                        .padding(18)
                }
            }
        }
        .modifier(Shake(amount: 9, animatableData: shake))
    }

    // MARK: Sealed pack

    private var packStage: some View {
        VStack(spacing: 28) {
            Spacer()
            ZStack {
                Circle()
                    .fill(RadialGradient(colors: [packColor.opacity(0.8), .clear], center: .center,
                                         startRadius: 0, endRadius: 200))
                    .frame(width: 420, height: 420)
                    .scaleEffect(1 + charge * 0.5)
                    .opacity(0.5 + Double(charge) * 0.5)
                PackArt(pack: session.pack, torn: torn)
                    .frame(width: 230, height: 340)
                    .shadow(color: packColor.opacity(0.7), radius: 26)
                    .scaleEffect(stage == .ripping ? 1 + charge * 0.06 : 1)
                    .rotationEffect(.degrees(float ? 2.5 : -2.5))
                    .offset(y: float ? -10 : 10)
                    .modifier(Shake(amount: 7, animatableData: charge * 14))
            }
            .contentShape(Rectangle())
            .onTapGesture { startRip() }

            Text(stage == .sealed ? "Tap to open" : " ")
                .font(.system(.headline, design: .rounded))
                .foregroundStyle(.white.opacity(0.85))
                .opacity(float ? 1 : 0.4)
            Spacer()
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true)) { float = true }
        }
    }

    private func startRip() {
        guard stage == .sealed else { return }
        stage = .ripping
        impact(.light)
        withAnimation(.easeIn(duration: 1.0)) { charge = 1 }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            impact(.heavy)
            burstStart = Date()
            pulseFlash(.white, peak: 0.8)
            withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) { torn = true }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.7) {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) { stage = .reveal }
        }
    }

    // MARK: Reveal

    private var revealStage: some View {
        VStack(spacing: 16) {
            HStack {
                Text("\(index + 1) / \(cards.count)")
                    .font(.system(.headline, design: .rounded))
                    .foregroundStyle(.white.opacity(0.7))
                Spacer()
                Button("Skip") { goSummary() }
                    .font(.system(.headline, design: .rounded))
                    .foregroundStyle(Theme.cyan)
            }
            .padding(.horizontal, 24).padding(.top, 8)

            Spacer(minLength: 0)

            ZStack {
                ForEach(Array(visibleRange.reversed()), id: \.self) { i in
                    slot(i)
                }
            }
            .frame(height: 400)

            labelArea

            Spacer(minLength: 0)
            Text(flipped ? "Tap for next" : " ")
                .font(.footnote).foregroundStyle(.white.opacity(0.6))
                .padding(.bottom, 8)
        }
        .contentShape(Rectangle())
        .onTapGesture { advance() }
    }

    private var visibleRange: Range<Int> { index..<min(index + 3, cards.count) }

    @ViewBuilder
    private func slot(_ i: Int) -> some View {
        let depth = i - index
        let isTop = depth == 0
        FlipView(angle: (isTop && flipped) ? 180 : 0,
                 front: CardFace(card: cards[i].card),
                 back: CardBack())
            .frame(width: 250)
            .shadow(color: isTop ? glow(for: i) : .clear, radius: isTop ? 26 : 0)
            .scaleEffect(isTop ? (flyAway ? 0.9 : 1) : 1 - CGFloat(depth) * 0.06)
            .offset(y: isTop ? (flyAway ? -720 : 0) : CGFloat(depth) * 14)
            .rotationEffect(.degrees(isTop && flyAway ? 14 : 0))
            .opacity(isTop ? (flyAway ? 0 : 1) : 1 - Double(depth) * 0.25)
            .zIndex(Double(-depth))
    }

    private func glow(for i: Int) -> Color {
        let r = cards[i].card.rarity
        if flipped { return r.color.opacity(0.85) }
        return r >= .rare ? r.color.opacity(0.9) : Color.white.opacity(0.25)
    }

    private var labelArea: some View {
        VStack(spacing: 8) {
            if flipped && labelShown {
                Text(current.card.name)
                    .font(.system(size: 28, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .shadow(color: current.card.rarity.color, radius: 12)
                    .transition(.scale.combined(with: .opacity))
                Text(current.card.rarity.title.uppercased())
                    .font(.system(size: 14, weight: .heavy, design: .rounded))
                    .tracking(3)
                    .foregroundStyle(current.card.rarity.color)
                    .transition(.scale.combined(with: .opacity))
                if current.isNew {
                    Text("NEW")
                        .font(.caption.weight(.heavy)).foregroundStyle(.black)
                        .padding(.horizontal, 12).padding(.vertical, 4)
                        .background(Capsule().fill(Theme.goldGradient))
                        .transition(.scale.combined(with: .opacity))
                }
            } else if !flipped {
                Text("Tap to reveal")
                    .font(.system(.headline, design: .rounded))
                    .foregroundStyle(.white.opacity(0.7))
            }
        }
        .frame(height: 96)
    }

    private func advance() {
        guard stage == .reveal, !busy else { return }
        if !flipped {
            reveal()
        } else if index < cards.count - 1 {
            busy = true
            withAnimation(.easeIn(duration: 0.3)) {
                flyAway = true
                labelShown = false
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.78)) {
                    index += 1
                    flyAway = false
                    flipped = false
                }
                busy = false
            }
        } else {
            goSummary()
        }
    }

    private func reveal() {
        let r = current.card.rarity
        busy = true
        withAnimation(.spring(response: r >= .epic ? 0.95 : 0.65, dampingFraction: 0.72)) {
            flipped = true
        }
        effectRarity = r
        effectStart = Date().addingTimeInterval(0.25)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            switch r {
            case .common, .uncommon:
                impact(.light)
            case .rare:
                impact(.medium)
                pulseFlash(Theme.gold, peak: 0.25)
            case .epic:
                impact(.heavy)
                pulseFlash(Theme.cyan, peak: 0.45)
                withAnimation(.linear(duration: 0.5)) { shake += 2 }
            case .legendary:
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                pulseFlash(.white, peak: 0.9)
                withAnimation(.linear(duration: 0.7)) { shake += 3 }
            }
            withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) { labelShown = true }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { busy = false }
    }

    private func goSummary() {
        withAnimation(.easeInOut(duration: 0.4)) { stage = .summary }
    }

    // MARK: Summary

    @ViewBuilder
    private var summaryStage: some View {
        let best = cards.max { $0.card.rarity < $1.card.rarity } ?? cards[0]
        let total = cards.reduce(0) { $0 + $1.card.rarity.sellValue }
        VStack(spacing: 14) {
            Text("Pack opened!")
                .font(.system(size: 32, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .shadow(color: Theme.violet, radius: 14)
                .padding(.top, 28)
            Text(best.card.rarity >= .rare ? "Best pull: \(best.card.name)" : "Nice pull!")
                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                .foregroundStyle(best.card.rarity.color)
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 104), spacing: 14)], spacing: 14) {
                    ForEach(Array(cards.enumerated()), id: \.element.id) { i, p in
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
                            .shadow(color: p.card.rarity >= .rare ? p.card.rarity.color.opacity(0.7) : .clear,
                                    radius: 10)
                            .scaleEffect(summaryShown ? 1 : 0.2)
                            .rotationEffect(.degrees(summaryShown ? 0 : -12))
                            .opacity(summaryShown ? 1 : 0)
                            .animation(.spring(response: 0.55, dampingFraction: 0.68)
                                .delay(Double(i) * 0.09), value: summaryShown)
                    }
                }
                .padding()
            }
            Text("Total value: \(total) coins")
                .font(.system(.footnote, design: .rounded).weight(.semibold))
                .foregroundStyle(Theme.gold)
            Button("Done") { dismiss() }
                .buttonStyle(GoldButtonStyle())
                .padding(.horizontal, 28).padding(.bottom, 12)
        }
        .onAppear { summaryShown = true }
    }

    // MARK: Helpers

    private func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }

    private func pulseFlash(_ color: Color, peak: Double) {
        flashColor = color
        withAnimation(.easeOut(duration: 0.1)) { flash = peak }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            withAnimation(.easeOut(duration: 0.7)) { flash = 0 }
        }
    }
}

// MARK: - Pack artwork

struct PackFace: View {
    let pack: PackType

    var body: some View {
        GeometryReader { g in
            let w = g.size.width
            let h = g.size.height
            let shape = RoundedRectangle(cornerRadius: w * 0.09, style: .continuous)
            ZStack {
                LinearGradient(colors: [pack.colors[0], pack.colors[1]],
                               startPoint: .topLeading, endPoint: .bottomTrailing)

                Canvas { ctx, size in
                    var x = -size.height
                    while x < size.width {
                        var p = Path()
                        p.move(to: CGPoint(x: x, y: size.height))
                        p.addLine(to: CGPoint(x: x + size.height, y: 0))
                        ctx.stroke(p, with: .color(.white.opacity(0.07)), lineWidth: w * 0.05)
                        x += w * 0.12
                    }
                }

                Canvas { ctx, size in
                    let band = size.height * 0.1
                    var y: CGFloat = 2
                    while y < band {
                        var top = Path()
                        top.move(to: CGPoint(x: 0, y: y))
                        top.addLine(to: CGPoint(x: size.width, y: y))
                        ctx.stroke(top, with: .color(.black.opacity(0.25)), lineWidth: 1)
                        var bottom = Path()
                        bottom.move(to: CGPoint(x: 0, y: size.height - y))
                        bottom.addLine(to: CGPoint(x: size.width, y: size.height - y))
                        ctx.stroke(bottom, with: .color(.black.opacity(0.25)), lineWidth: 1)
                        y += 3.5
                    }
                }

                VStack(spacing: h * 0.03) {
                    Spacer()
                    ZStack {
                        Circle().fill(Color.black.opacity(0.25))
                        Circle().strokeBorder(Color.white.opacity(0.7), lineWidth: 2)
                        Image(systemName: pack.symbol)
                            .font(.system(size: w * 0.3))
                            .foregroundStyle(.white)
                    }
                    .frame(width: w * 0.55, height: w * 0.55)
                    Text(pack.name.uppercased())
                        .font(.system(size: w * 0.085, weight: .heavy, design: .rounded))
                        .tracking(1.2)
                        .foregroundStyle(.white)
                        .lineLimit(1).minimumScaleFactor(0.5)
                        .shadow(radius: 4)
                    Text("\(pack.cardCount) CARDS")
                        .font(.system(size: w * 0.06, weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.8))
                    Spacer()
                }
                .padding(.horizontal, w * 0.06)

                TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { tl in
                    let t = tl.date.timeIntervalSinceReferenceDate
                    let phase = CGFloat(t.truncatingRemainder(dividingBy: 3.2) / 3.2)
                    LinearGradient(colors: [.clear, .white.opacity(0.5), .clear],
                                   startPoint: .leading, endPoint: .trailing)
                        .frame(width: w * 0.45)
                        .offset(x: (phase * 2 - 1) * w * 1.1)
                        .rotationEffect(.degrees(20))
                        .blendMode(.plusLighter)
                }

                shape.strokeBorder(
                    LinearGradient(colors: [.white.opacity(0.8), .white.opacity(0.15), .white.opacity(0.6)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    lineWidth: max(1.5, w * 0.015))
            }
            .clipShape(shape)
        }
    }
}

/// Zigzag tear line shared by the top strip and the pack body.
struct TearShape: Shape {
    let topPart: Bool
    let ratio: CGFloat

    func path(in rect: CGRect) -> Path {
        let ty = rect.height * ratio
        let teeth = 14
        let step = rect.width / CGFloat(teeth)
        var p = Path()
        if topPart {
            p.move(to: CGPoint(x: 0, y: 0))
            p.addLine(to: CGPoint(x: rect.width, y: 0))
            for i in stride(from: teeth, through: 0, by: -1) {
                let y = ty + (i % 2 == 0 ? 0 : 5)
                p.addLine(to: CGPoint(x: CGFloat(i) * step, y: y))
            }
        } else {
            p.move(to: CGPoint(x: 0, y: ty))
            for i in 0...teeth {
                let y = ty + (i % 2 == 0 ? 0 : 5)
                p.addLine(to: CGPoint(x: CGFloat(i) * step, y: y))
            }
            p.addLine(to: CGPoint(x: rect.width, y: rect.height))
            p.addLine(to: CGPoint(x: 0, y: rect.height))
        }
        p.closeSubpath()
        return p
    }
}

struct PackArt: View {
    let pack: PackType
    var torn: Bool
    private let topRatio: CGFloat = 0.13

    var body: some View {
        GeometryReader { g in
            let h = g.size.height
            ZStack {
                PackFace(pack: pack)
                    .clipShape(TearShape(topPart: false, ratio: topRatio))

                Rectangle()
                    .fill(LinearGradient(colors: [.white, Theme.gold.opacity(0.7), .clear],
                                         startPoint: .top, endPoint: .bottom))
                    .frame(height: h * 0.35)
                    .frame(maxHeight: .infinity, alignment: .top)
                    .offset(y: h * topRatio)
                    .opacity(torn ? 1 : 0)
                    .blendMode(.plusLighter)

                PackFace(pack: pack)
                    .clipShape(TearShape(topPart: true, ratio: topRatio))
                    .offset(y: torn ? -h * 0.9 : 0)
                    .rotationEffect(.degrees(torn ? -28 : 0), anchor: .topLeading)
                    .opacity(torn ? 0 : 1)
            }
        }
    }
}
