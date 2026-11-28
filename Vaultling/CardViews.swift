import SwiftUI

private let cardRatio: CGFloat = 0.714

// MARK: - Building blocks

struct Checker: View {
    let light: Color
    let dark: Color
    let cells: Int

    var body: some View {
        Canvas { ctx, size in
            let s = size.width / CGFloat(cells)
            let rows = Int(ceil(size.height / s))
            for r in 0..<rows {
                for c in 0..<cells {
                    let rect = CGRect(x: CGFloat(c) * s, y: CGFloat(r) * s, width: s, height: s)
                    ctx.fill(Path(rect), with: .color((r + c) % 2 == 0 ? light : dark))
                }
            }
        }
    }
}

struct Starfield: View {
    let seed: Int

    var body: some View {
        Canvas { ctx, size in
            var state = UInt64(seed) &* 7919 &+ 17
            func next() -> Double {
                state = state &* 6364136223846793005 &+ 1442695040888963407
                return Double(state >> 33) / 2147483648.0
            }
            for _ in 0..<45 {
                let x = next() * size.width
                let y = next() * size.height
                let r = next() * 1.8 + 0.5
                let a = 0.35 + next() * 0.65
                ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: r, height: r)),
                         with: .color(.white.opacity(a)))
            }
        }
    }
}

struct HueCycle: ViewModifier {
    let active: Bool
    @State private var angle = 0.0

    func body(content: Content) -> some View {
        content
            .hueRotation(.degrees(active ? angle : 0))
            .onAppear {
                guard active else { return }
                withAnimation(.linear(duration: 6).repeatForever(autoreverses: false)) {
                    angle = 360
                }
            }
    }
}

struct PieceGlyph: View {
    let piece: Piece
    let style: PieceStyle
    let size: CGFloat
    var cycle = false

    var body: some View {
        let d = size * 0.02
        let offsets: [CGSize] = [
            CGSize(width: d, height: 0), CGSize(width: -d, height: 0),
            CGSize(width: 0, height: d), CGSize(width: 0, height: -d),
            CGSize(width: d, height: d), CGSize(width: -d, height: -d),
            CGSize(width: d, height: -d), CGSize(width: -d, height: d),
        ]
        let glyph = Text(piece.glyph).font(.system(size: size))
        ZStack {
            ForEach(0..<offsets.count, id: \.self) { i in
                glyph.foregroundColor(style.outline).offset(offsets[i])
            }
            glyph.foregroundStyle(LinearGradient(colors: style.piece, startPoint: .top, endPoint: .bottom))
            glyph.foregroundStyle(LinearGradient(
                colors: [.white.opacity(0.75), .white.opacity(0)],
                startPoint: .topLeading, endPoint: UnitPoint(x: 0.6, y: 0.55)))
        }
        .shadow(color: style.accent.opacity(0.65), radius: size * 0.14, y: size * 0.03)
        .modifier(HueCycle(active: cycle))
        .frame(height: size * 1.25)
    }
}

// MARK: - Cards

struct CardFace: View {
    let card: CardDef

    var body: some View {
        GeometryReader { g in
            let w = g.size.width
            let st = card.rarity.style
            let shape = RoundedRectangle(cornerRadius: w * 0.08, style: .continuous)
            ZStack {
                shape.fill(LinearGradient(colors: st.bg, startPoint: .top, endPoint: .bottom))

                Checker(light: st.squareLight, dark: st.squareDark, cells: 8)
                    .opacity(0.32)
                    .mask(LinearGradient(colors: [.clear, .black], startPoint: .center, endPoint: .bottom))

                if card.rarity == .legendary {
                    Starfield(seed: card.id)
                    LinearGradient(colors: [.pink, .orange, .yellow, .green, .cyan, .purple],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                        .opacity(0.16).blendMode(.screen)
                }

                Circle()
                    .fill(RadialGradient(colors: [st.accent.opacity(0.55), .clear],
                                         center: .center, startRadius: 0, endRadius: w * 0.5))
                    .frame(width: w, height: w)
                    .offset(y: -w * 0.05)

                VStack(spacing: 0) {
                    HStack {
                        Text(card.rarity.title.uppercased())
                            .font(.system(size: w * 0.07, weight: .heavy, design: .rounded))
                            .tracking(1)
                            .foregroundStyle(card.rarity.color)
                        Spacer()
                        Text("#\(card.id + 1)")
                            .font(.system(size: w * 0.07, weight: .bold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.7))
                    }
                    Spacer(minLength: 0)
                    PieceGlyph(piece: card.piece, style: st, size: w * 0.56,
                               cycle: card.rarity == .legendary)
                    Spacer(minLength: 0)
                    VStack(spacing: w * 0.01) {
                        Text(card.name)
                            .font(.system(size: w * 0.11, weight: .heavy, design: .rounded))
                            .foregroundStyle(.white)
                            .lineLimit(1).minimumScaleFactor(0.6)
                        Text("\(card.rarity.sellValue) coins")
                            .font(.system(size: w * 0.065, weight: .semibold, design: .rounded))
                            .foregroundStyle(Theme.gold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, w * 0.03)
                    .background(RoundedRectangle(cornerRadius: w * 0.04).fill(Color.black.opacity(0.45)))
                    .overlay(RoundedRectangle(cornerRadius: w * 0.04)
                        .strokeBorder(st.accent.opacity(0.5), lineWidth: 1))
                }
                .padding(w * 0.07)

                shape.inset(by: w * 0.03).strokeBorder(st.accent.opacity(0.35), lineWidth: 1)
                shape.strokeBorder(
                    LinearGradient(colors: st.border, startPoint: .topLeading, endPoint: .bottomTrailing),
                    lineWidth: max(2.5, w * 0.022))
            }
            .shimmer(card.rarity >= .epic)
            .clipShape(shape)
        }
        .aspectRatio(cardRatio, contentMode: .fit)
    }
}

struct CardBack: View {
    var body: some View {
        GeometryReader { g in
            let w = g.size.width
            let shape = RoundedRectangle(cornerRadius: w * 0.08, style: .continuous)
            ZStack {
                shape.fill(Color(red: 0.08, green: 0.05, blue: 0.2))
                Checker(light: rgb(0.24, 0.13, 0.42), dark: rgb(0.09, 0.05, 0.2), cells: 7)
                Circle()
                    .fill(RadialGradient(colors: [Color.black.opacity(0.75), .clear],
                                         center: .center, startRadius: 0, endRadius: w * 0.45))
                    .frame(width: w * 0.95, height: w * 0.95)
                PieceGlyph(piece: .king, style: Rarity.rare.style, size: w * 0.45)
                shape.inset(by: w * 0.04).strokeBorder(Theme.gold.opacity(0.45), lineWidth: 1.5)
                shape.strokeBorder(Theme.goldGradient, lineWidth: max(2.5, w * 0.022))
            }
            .clipShape(shape)
        }
        .aspectRatio(cardRatio, contentMode: .fit)
    }
}

struct LockedCard: View {
    let piece: Piece

    var body: some View {
        GeometryReader { g in
            let w = g.size.width
            let shape = RoundedRectangle(cornerRadius: w * 0.08, style: .continuous)
            ZStack {
                shape.fill(Color.white.opacity(0.05))
                shape.strokeBorder(Color.white.opacity(0.12), style: StrokeStyle(lineWidth: 1.5, dash: [5]))
                Text(piece.glyph)
                    .font(.system(size: w * 0.5))
                    .foregroundStyle(.white.opacity(0.12))
            }
        }
        .aspectRatio(cardRatio, contentMode: .fit)
    }
}

/// 3D flip. `angle` 0 = back showing, 180 = front showing.
struct FlipView<Front: View, Back: View>: View, Animatable {
    var angle: Double
    let front: Front
    let back: Back

    var animatableData: Double {
        get { angle }
        set { angle = newValue }
    }

    var body: some View {
        ZStack {
            front
                .opacity(angle >= 90 ? 1 : 0)
                .rotation3DEffect(.degrees(angle - 180), axis: (x: 0, y: 1, z: 0))
            back
                .opacity(angle < 90 ? 1 : 0)
                .rotation3DEffect(.degrees(angle), axis: (x: 0, y: 1, z: 0))
        }
    }
}

struct Shimmer: ViewModifier {
    @State private var phase: CGFloat = -1

    func body(content: Content) -> some View {
        content
            .overlay(
                GeometryReader { g in
                    LinearGradient(colors: [.clear, .white.opacity(0.35), .clear],
                                   startPoint: .leading, endPoint: .trailing)
                        .frame(width: g.size.width * 0.6)
                        .offset(x: phase * g.size.width * 1.6)
                        .rotationEffect(.degrees(20))
                        .blendMode(.plusLighter)
                }
                .allowsHitTesting(false)
            )
            .onAppear {
                withAnimation(.linear(duration: 2.6).repeatForever(autoreverses: false)) {
                    phase = 1
                }
            }
    }
}

extension View {
    @ViewBuilder func shimmer(_ on: Bool) -> some View {
        if on { modifier(Shimmer()) } else { self }
    }
}
