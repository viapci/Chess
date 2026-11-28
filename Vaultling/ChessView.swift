import SwiftUI
import UIKit

enum GameResult: Equatable {
    case win, lose, draw
}

@MainActor
final class ChessGame: ObservableObject {
    @Published var position = Position.initial()
    @Published var selected: Int? = nil
    @Published var targets: [Move] = []
    @Published var lastMove: Move? = nil
    @Published var checkSquare: Int? = nil
    @Published var captured: [ChessPiece] = []
    @Published var thinking = false
    @Published var difficulty: Difficulty = .medium
    @Published var result: GameResult? = nil
    @Published var rewardPaid = 0
    @Published var resultStamp = Date.distantPast

    let player: PColor = .white
    var onFinish: ((Bool, Int) -> Void)?
    private var gameToken = 0

    func newGame() {
        gameToken += 1
        withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
            position = Position.initial()
            selected = nil
            targets = []
            lastMove = nil
            checkSquare = nil
            captured = []
            thinking = false
            result = nil
            rewardPaid = 0
        }
    }

    func tap(_ i: Int) {
        guard result == nil, !thinking, position.turn == player else { return }
        if selected != nil, let m = targets.first(where: { $0.to == i }) {
            perform(m)
            return
        }
        if let p = position.sq[i], p.color == player {
            UISelectionFeedbackGenerator().selectionChanged()
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                selected = i
                targets = position.legalMoves(player).filter { $0.from == i }
            }
        } else {
            withAnimation(.easeOut(duration: 0.15)) {
                selected = nil
                targets = []
            }
        }
    }

    private func perform(_ m: Move) {
        var pos = position
        let cap = pos.apply(m)
        UIImpactFeedbackGenerator(style: cap == nil ? .light : .medium).impactOccurred()
        withAnimation(.spring(response: 0.38, dampingFraction: 0.78)) {
            if let c = cap { captured.append(c) }
            position = pos
            lastMove = m
            selected = nil
            targets = []
        }
        updateStatus()
        if result == nil && position.turn != player { aiMove() }
    }

    private func updateStatus() {
        let side = position.turn
        let moves = position.legalMoves(side)
        let king = position.kingSquare(side)
        var inCheck = false
        if let k = king { inCheck = position.isAttacked(k, by: side.opposite) }
        withAnimation(.easeInOut(duration: 0.25)) { checkSquare = inCheck ? king : nil }
        if moves.isEmpty {
            finish(inCheck ? (side == player ? .lose : .win) : .draw)
        } else if position.insufficientMaterial {
            finish(.draw)
        } else if inCheck {
            UINotificationFeedbackGenerator().notificationOccurred(.warning)
        }
    }

    private func finish(_ r: GameResult) {
        var coins = 0
        if r == .win { coins = difficulty.reward }
        if r == .draw { coins = difficulty.reward / 3 }
        rewardPaid = coins
        resultStamp = Date()
        withAnimation(.spring(response: 0.6, dampingFraction: 0.75)) { result = r }
        onFinish?(r == .win, coins)
        let kind: UINotificationFeedbackGenerator.FeedbackType = r == .win ? .success : (r == .lose ? .error : .warning)
        UINotificationFeedbackGenerator().notificationOccurred(kind)
    }

    private func aiMove() {
        thinking = true
        let pos = position
        let diff = difficulty
        let token = gameToken
        Task { [weak self] in
            let move = await Task.detached(priority: .userInitiated) {
                ChessAI.bestMove(pos, difficulty: diff)
            }.value
            try? await Task.sleep(nanoseconds: 300_000_000)
            guard let self = self, self.gameToken == token else { return }
            self.thinking = false
            if let m = move { self.perform(m) }
        }
    }
}

extension PieceStyle {
    /// Pieces of a material you haven't collected yet.
    static let plain = PieceStyle(
        bg: [], piece: [rgb(0.97, 0.97, 1.0), rgb(0.78, 0.8, 0.92)],
        outline: rgb(0.2, 0.2, 0.35), accent: rgb(0.7, 0.75, 1.0),
        squareLight: .clear, squareDark: .clear, border: [])

    /// The bot's pieces.
    static let obsidian = PieceStyle(
        bg: [], piece: [rgb(0.45, 0.4, 0.62), rgb(0.12, 0.1, 0.24), rgb(0.04, 0.03, 0.1)],
        outline: rgb(0.7, 0.3, 1.0), accent: rgb(0.9, 0.35, 0.95),
        squareLight: .clear, squareDark: .clear, border: [])
}

private struct Placed: Identifiable {
    let idx: Int
    let piece: ChessPiece
    var id: Int { piece.id }
}

struct ChessView: View {
    @EnvironmentObject private var game: ChessGame
    @EnvironmentObject private var store: GameStore
    @State private var hideResult = false

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground()
                ScrollView {
                    VStack(spacing: 14) {
                        opponentBar
                        BoardView()
                        playerBar
                        setPicker
                        Button { game.newGame() } label: {
                            Label("New game", systemImage: "arrow.counterclockwise")
                        }
                        .buttonStyle(GoldButtonStyle())
                    }
                    .padding()
                }
                if game.result != nil && !hideResult {
                    resultOverlay.transition(.opacity)
                }
            }
            .navigationTitle("Play")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) { CoinPill() }
            }
            .onChange(of: game.result) { _ in hideResult = false }
        }
    }

    // MARK: Bars

    private var opponentBar: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(Theme.glowGradient)
                Image(systemName: "sparkles").foregroundStyle(.white)
            }
            .frame(width: 42, height: 42)
            .shadow(color: Theme.violet.opacity(0.8), radius: 8)

            VStack(alignment: .leading, spacing: 2) {
                Text("Nova Bot").font(.system(.headline, design: .rounded).weight(.bold))
                if game.thinking {
                    HStack(spacing: 6) {
                        ProgressView().tint(Theme.cyan)
                        Text("thinking…").font(.caption).foregroundStyle(Theme.cyan)
                    }
                } else {
                    capturedRow(color: .white)
                }
            }
            Spacer()
            Menu {
                Picker("Difficulty", selection: $game.difficulty) {
                    ForEach(Difficulty.allCases) { d in
                        Text("\(d.rawValue) · win +\(d.reward)").tag(d)
                    }
                }
            } label: {
                HStack(spacing: 4) {
                    Text(game.difficulty.rawValue)
                    Image(systemName: "chevron.down").font(.caption2)
                }
                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 12).padding(.vertical, 7)
                .background(Capsule().fill(Theme.glowGradient))
            }
        }
        .padding(12)
        .glass(20)
    }

    private var playerBar: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(Color.white.opacity(0.15))
                Image(systemName: "person.fill").foregroundStyle(.white)
            }
            .frame(width: 42, height: 42)

            VStack(alignment: .leading, spacing: 2) {
                Text("You · \(store.chessSet.styleName) set")
                    .font(.system(.headline, design: .rounded).weight(.bold))
                capturedRow(color: .black)
            }
            Spacer()
            Text(statusText)
                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                .foregroundStyle(game.checkSquare != nil ? Color.red : Theme.cyan)
        }
        .padding(12)
        .glass(20)
    }

    private var statusText: String {
        if game.result != nil { return "Game over" }
        if game.thinking { return "Waiting…" }
        if game.checkSquare != nil { return "Check!" }
        return "Your move"
    }

    private func capturedRow(color: PColor) -> some View {
        HStack(spacing: 1) {
            ForEach(game.captured.filter { $0.color == color }) { p in
                Text(p.kind.glyph)
                    .font(.system(size: 17))
                    .foregroundStyle(color == .white ? Color.white : Theme.magenta)
            }
            if game.captured.filter({ $0.color == color }).isEmpty {
                Text(" ").font(.system(size: 17))
            }
        }
    }

    // MARK: Set picker

    private var setPicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Your piece set")
                .font(.system(.headline, design: .rounded).weight(.bold))
            Text("Pieces you've collected in a material show in that material. The rest stay plain. Open packs to complete sets!")
                .font(.caption).foregroundStyle(.secondary)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(Rarity.allCases, id: \.self) { r in
                        setChip(r)
                    }
                }
                .padding(.vertical, 4)
            }
        }
        .padding(14)
        .glass(20)
    }

    private func setChip(_ r: Rarity) -> some View {
        let owned = store.setProgress(r)
        let isSelected = store.chessSet == r
        return Button {
            if owned > 0 {
                UISelectionFeedbackGenerator().selectionChanged()
                withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { store.selectChessSet(r) }
            }
        } label: {
            VStack(spacing: 4) {
                PieceGlyph(piece: .knight, style: owned > 0 ? r.style : PieceStyle.plain, size: 34)
                Text(r.styleName)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                Text("\(owned)/6")
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(owned == 6 ? Theme.gold : Color.white.opacity(0.6))
            }
            .frame(width: 86)
            .padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(isSelected ? r.color.opacity(0.25) : Color.white.opacity(0.06)))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(isSelected ? r.color : Color.white.opacity(0.1), lineWidth: isSelected ? 2 : 1))
            .shadow(color: isSelected ? r.color.opacity(0.6) : .clear, radius: 10)
            .scaleEffect(isSelected ? 1.05 : 1)
            .opacity(owned > 0 ? 1 : 0.45)
            .overlay {
                if owned == 0 {
                    Image(systemName: "lock.fill").foregroundStyle(.white.opacity(0.7))
                }
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: Result

    private var resultOverlay: some View {
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()
            if game.result == .win {
                BurstEffect(start: game.resultStamp,
                            colors: [Theme.gold, Theme.cyan, Theme.magenta, .white],
                            count: 90, rays: 16, rings: 3, power: 1.3, duration: 2.4)
                    .ignoresSafeArea()
            }
            VStack(spacing: 14) {
                Text(resultTitle)
                    .font(.system(size: 38, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .shadow(color: game.result == .win ? Theme.gold : Theme.violet, radius: 16)
                Text(resultSubtitle)
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundStyle(.white.opacity(0.8))
                if game.rewardPaid > 0 {
                    Label("+\(game.rewardPaid) coins", systemImage: "dollarsign.circle.fill")
                        .font(.system(.title3, design: .rounded).weight(.bold))
                        .foregroundStyle(Theme.gold)
                }
                Button("Play again") { game.newGame() }
                    .buttonStyle(GoldButtonStyle())
                Button("Review board") {
                    withAnimation { hideResult = true }
                }
                .foregroundStyle(.white.opacity(0.7))
            }
            .padding(26)
            .glass(28)
            .padding(32)
        }
    }

    private var resultTitle: String {
        switch game.result {
        case .win: return "Victory!"
        case .lose: return "Defeat"
        case .draw: return "Draw"
        case .none: return ""
        }
    }

    private var resultSubtitle: String {
        switch game.result {
        case .win: return "You beat Nova Bot (\(game.difficulty.rawValue))."
        case .lose: return "Nova Bot got you this time."
        case .draw: return "Neither side could break through."
        case .none: return ""
        }
    }
}

struct BoardView: View {
    @EnvironmentObject private var game: ChessGame
    @EnvironmentObject private var store: GameStore

    private var placed: [Placed] {
        game.position.sq.enumerated().compactMap { pair in
            pair.element.map { Placed(idx: pair.offset, piece: $0) }
        }
    }

    var body: some View {
        GeometryReader { g in
            let s = g.size.width / 8
            ZStack(alignment: .topLeading) {
                ForEach(0..<64, id: \.self) { i in
                    square(i, s)
                        .frame(width: s, height: s)
                        .position(x: CGFloat(i % 8) * s + s / 2, y: CGFloat(i / 8) * s + s / 2)
                }
                ForEach(placed) { item in
                    pieceView(item, s)
                }
            }
            .frame(width: g.size.width, height: g.size.width)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(LinearGradient(colors: [Theme.cyan.opacity(0.8), Theme.violet.opacity(0.8)],
                                                 startPoint: .topLeading, endPoint: .bottomTrailing),
                                  lineWidth: 2))
            .shadow(color: Theme.violet.opacity(0.55), radius: 22)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    private func square(_ i: Int, _ s: CGFloat) -> some View {
        let r = i / 8
        let c = i % 8
        let light = (r + c) % 2 == 0
        let isTarget = game.targets.contains(where: { $0.to == i })
        let isCapture = isTarget && game.position.sq[i] != nil
        return ZStack {
            Rectangle().fill(light ? rgb(0.42, 0.38, 0.78) : rgb(0.17, 0.13, 0.42))
            if game.lastMove?.from == i || game.lastMove?.to == i {
                Rectangle().fill(Theme.cyan.opacity(0.28))
            }
            if game.selected == i {
                Rectangle().fill(Theme.gold.opacity(0.45))
            }
            if game.checkSquare == i {
                Circle().fill(RadialGradient(colors: [Color.red.opacity(0.9), .clear],
                                             center: .center, startRadius: 0, endRadius: s * 0.7))
            }
            if isTarget {
                if isCapture {
                    Circle().strokeBorder(Theme.gold, lineWidth: 3).padding(s * 0.08)
                } else {
                    Circle().fill(Theme.cyan.opacity(0.7)).frame(width: s * 0.3, height: s * 0.3)
                        .shadow(color: Theme.cyan, radius: 6)
                }
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { game.tap(i) }
    }

    private func style(for piece: ChessPiece) -> PieceStyle {
        if piece.color == game.player {
            return store.owns(piece.kind, in: store.chessSet) ? store.chessSet.style : PieceStyle.plain
        }
        return PieceStyle.obsidian
    }

    private func pieceView(_ item: Placed, _ s: CGFloat) -> some View {
        PieceGlyph(piece: item.piece.kind, style: style(for: item.piece), size: s * 0.62)
            .frame(width: s, height: s)
            .scaleEffect(game.selected == item.idx ? 1.14 : 1)
            .position(x: CGFloat(item.idx % 8) * s + s / 2, y: CGFloat(item.idx / 8) * s + s / 2)
            .allowsHitTesting(false)
            .transition(.scale.combined(with: .opacity))
    }
}
