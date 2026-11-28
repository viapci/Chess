import Foundation

enum PColor: Equatable {
    case white, black
    var opposite: PColor { self == .white ? .black : .white }
}

struct ChessPiece: Identifiable, Equatable {
    let id: Int
    var kind: Piece
    let color: PColor
    var hasMoved = false
}

struct Move: Equatable {
    let from: Int
    let to: Int
    var promotion: Piece? = nil
}

private let knightSteps: [(Int, Int)] = [(-2, -1), (-2, 1), (-1, -2), (-1, 2), (1, -2), (1, 2), (2, -1), (2, 1)]
private let kingSteps: [(Int, Int)] = [(-1, -1), (-1, 0), (-1, 1), (0, -1), (0, 1), (1, -1), (1, 0), (1, 1)]
private let rookDirs: [(Int, Int)] = [(-1, 0), (1, 0), (0, -1), (0, 1)]
private let bishopDirs: [(Int, Int)] = [(-1, -1), (-1, 1), (1, -1), (1, 1)]

/// Squares are 0...63, index 0 = a8 (top-left), row = i / 8, col = i % 8. White starts at the bottom.
struct Position {
    var sq: [ChessPiece?] = Array(repeating: nil, count: 64)
    var turn: PColor = .white
    var ep: Int? = nil

    static func initial() -> Position {
        var p = Position()
        var id = 0
        let back: [Piece] = [.rook, .knight, .bishop, .queen, .king, .bishop, .knight, .rook]
        for c in 0..<8 {
            p.sq[c] = ChessPiece(id: id, kind: back[c], color: .black); id += 1
            p.sq[8 + c] = ChessPiece(id: id, kind: .pawn, color: .black); id += 1
            p.sq[48 + c] = ChessPiece(id: id, kind: .pawn, color: .white); id += 1
            p.sq[56 + c] = ChessPiece(id: id, kind: back[c], color: .white); id += 1
        }
        return p
    }

    func kingSquare(_ color: PColor) -> Int? {
        for i in 0..<64 {
            if let p = sq[i], p.kind == .king, p.color == color { return i }
        }
        return nil
    }

    func isAttacked(_ idx: Int, by color: PColor) -> Bool {
        let r = idx / 8
        let c = idx % 8
        let pr = color == .white ? r + 1 : r - 1
        if pr >= 0 && pr < 8 {
            for dc in [-1, 1] {
                let cc = c + dc
                if cc >= 0 && cc < 8, let p = sq[pr * 8 + cc], p.color == color, p.kind == .pawn { return true }
            }
        }
        for (dr, dc) in knightSteps {
            let rr = r + dr
            let cc = c + dc
            if rr >= 0 && rr < 8 && cc >= 0 && cc < 8,
               let p = sq[rr * 8 + cc], p.color == color, p.kind == .knight { return true }
        }
        for (dr, dc) in kingSteps {
            let rr = r + dr
            let cc = c + dc
            if rr >= 0 && rr < 8 && cc >= 0 && cc < 8,
               let p = sq[rr * 8 + cc], p.color == color, p.kind == .king { return true }
        }
        for (dr, dc) in rookDirs {
            var rr = r + dr
            var cc = c + dc
            while rr >= 0 && rr < 8 && cc >= 0 && cc < 8 {
                if let p = sq[rr * 8 + cc] {
                    if p.color == color && (p.kind == .rook || p.kind == .queen) { return true }
                    break
                }
                rr += dr
                cc += dc
            }
        }
        for (dr, dc) in bishopDirs {
            var rr = r + dr
            var cc = c + dc
            while rr >= 0 && rr < 8 && cc >= 0 && cc < 8 {
                if let p = sq[rr * 8 + cc] {
                    if p.color == color && (p.kind == .bishop || p.kind == .queen) { return true }
                    break
                }
                rr += dr
                cc += dc
            }
        }
        return false
    }

    private func slide(_ i: Int, _ dirs: [(Int, Int)], _ color: PColor, into out: inout [Move]) {
        let r = i / 8
        let c = i % 8
        for (dr, dc) in dirs {
            var rr = r + dr
            var cc = c + dc
            while rr >= 0 && rr < 8 && cc >= 0 && cc < 8 {
                let t = rr * 8 + cc
                if let q = sq[t] {
                    if q.color != color { out.append(Move(from: i, to: t)) }
                    break
                }
                out.append(Move(from: i, to: t))
                rr += dr
                cc += dc
            }
        }
    }

    private func step(_ i: Int, _ steps: [(Int, Int)], _ color: PColor, into out: inout [Move]) {
        let r = i / 8
        let c = i % 8
        for (dr, dc) in steps {
            let rr = r + dr
            let cc = c + dc
            guard rr >= 0 && rr < 8 && cc >= 0 && cc < 8 else { continue }
            let t = rr * 8 + cc
            if let q = sq[t], q.color == color { continue }
            out.append(Move(from: i, to: t))
        }
    }

    func pseudoMoves(_ color: PColor) -> [Move] {
        var out: [Move] = []
        for i in 0..<64 {
            guard let p = sq[i], p.color == color else { continue }
            let r = i / 8
            let c = i % 8
            switch p.kind {
            case .pawn:
                let dir = color == .white ? -1 : 1
                let startRow = color == .white ? 6 : 1
                let promoRow = color == .white ? 0 : 7
                let r1 = r + dir
                guard r1 >= 0 && r1 < 8 else { break }
                let t = r1 * 8 + c
                if sq[t] == nil {
                    out.append(Move(from: i, to: t, promotion: r1 == promoRow ? .queen : nil))
                    if r == startRow {
                        let t2 = (r + 2 * dir) * 8 + c
                        if sq[t2] == nil { out.append(Move(from: i, to: t2)) }
                    }
                }
                for dc in [-1, 1] {
                    let cc = c + dc
                    guard cc >= 0 && cc < 8 else { continue }
                    let tt = r1 * 8 + cc
                    if let q = sq[tt] {
                        if q.color != color {
                            out.append(Move(from: i, to: tt, promotion: r1 == promoRow ? .queen : nil))
                        }
                    } else if let e = ep, e == tt {
                        out.append(Move(from: i, to: tt))
                    }
                }
            case .knight:
                step(i, knightSteps, color, into: &out)
            case .king:
                step(i, kingSteps, color, into: &out)
            case .bishop:
                slide(i, bishopDirs, color, into: &out)
            case .rook:
                slide(i, rookDirs, color, into: &out)
            case .queen:
                slide(i, rookDirs, color, into: &out)
                slide(i, bishopDirs, color, into: &out)
            }
        }
        return out
    }

    func castlingMoves(_ color: PColor) -> [Move] {
        let row = color == .white ? 7 : 0
        let ks = row * 8 + 4
        guard let king = sq[ks], king.kind == .king, king.color == color, !king.hasMoved else { return [] }
        let enemy = color.opposite
        if isAttacked(ks, by: enemy) { return [] }
        var out: [Move] = []

        if let rk = sq[row * 8 + 7], rk.kind == .rook, rk.color == color, !rk.hasMoved {
            let free = sq[row * 8 + 5] == nil && sq[row * 8 + 6] == nil
            let safe = !isAttacked(row * 8 + 5, by: enemy) && !isAttacked(row * 8 + 6, by: enemy)
            if free && safe { out.append(Move(from: ks, to: row * 8 + 6)) }
        }
        if let rq = sq[row * 8], rq.kind == .rook, rq.color == color, !rq.hasMoved {
            let free = sq[row * 8 + 1] == nil && sq[row * 8 + 2] == nil && sq[row * 8 + 3] == nil
            let safe = !isAttacked(row * 8 + 2, by: enemy) && !isAttacked(row * 8 + 3, by: enemy)
            if free && safe { out.append(Move(from: ks, to: row * 8 + 2)) }
        }
        return out
    }

    func legalMoves(_ color: PColor) -> [Move] {
        var out: [Move] = []
        for m in pseudoMoves(color) {
            var p = self
            p.apply(m)
            if let k = p.kingSquare(color), !p.isAttacked(k, by: color.opposite) { out.append(m) }
        }
        out += castlingMoves(color)
        return out
    }

    /// Applies a move and returns the captured piece, if any.
    @discardableResult
    mutating func apply(_ m: Move) -> ChessPiece? {
        guard var piece = sq[m.from] else { return nil }
        var captured = sq[m.to]

        if piece.kind == .pawn, let e = ep, m.to == e, captured == nil, (m.from % 8) != (m.to % 8) {
            let capIdx = (m.from / 8) * 8 + (m.to % 8)
            captured = sq[capIdx]
            sq[capIdx] = nil
        }

        if piece.kind == .king, abs(m.to - m.from) == 2 {
            let row = m.from / 8
            let rookFrom = m.to > m.from ? row * 8 + 7 : row * 8
            let rookTo = m.to > m.from ? row * 8 + 5 : row * 8 + 3
            var rook = sq[rookFrom]
            rook?.hasMoved = true
            sq[rookTo] = rook
            sq[rookFrom] = nil
        }

        ep = nil
        if piece.kind == .pawn, abs(m.to - m.from) == 16 { ep = (m.from + m.to) / 2 }

        piece.hasMoved = true
        if let promo = m.promotion { piece.kind = promo }
        sq[m.to] = piece
        sq[m.from] = nil
        turn = turn.opposite
        return captured
    }

    var insufficientMaterial: Bool {
        var minors = 0
        for slot in sq {
            guard let p = slot else { continue }
            switch p.kind {
            case .king: continue
            case .knight, .bishop: minors += 1
            default: return false
            }
        }
        return minors <= 1
    }
}

enum Difficulty: String, CaseIterable, Identifiable {
    case easy = "Cadet"
    case medium = "Captain"
    case hard = "Commander"

    var id: String { rawValue }
    var depth: Int {
        switch self {
        case .easy: return 1
        case .medium: return 2
        case .hard: return 3
        }
    }
    var noise: Int {
        switch self {
        case .easy: return 160
        case .medium: return 25
        case .hard: return 0
        }
    }
    var reward: Int {
        switch self {
        case .easy: return 30
        case .medium: return 70
        case .hard: return 140
        }
    }
}

enum ChessAI {
    static let values = [100, 320, 330, 500, 900, 0]

    static func evaluate(_ pos: Position) -> Int {
        var score = 0
        for i in 0..<64 {
            guard let p = pos.sq[i] else { continue }
            let r = i / 8
            let c = i % 8
            var v = values[p.kind.rawValue]
            let cd = abs(Double(c) - 3.5) + abs(Double(r) - 3.5)
            switch p.kind {
            case .pawn:
                let adv = p.color == .white ? (6 - r) : (r - 1)
                v += adv * 8
                if c >= 2 && c <= 5 { v += adv * 3 }
            case .knight, .bishop:
                v += Int((7 - cd) * 4)
            case .queen:
                v += Int(7 - cd)
            case .rook:
                let seventh = p.color == .white ? 1 : 6
                if r == seventh { v += 20 }
            case .king:
                let home = p.color == .white ? 7 : 0
                if r == home {
                    v += 10
                    if c == 6 || c == 2 { v += 20 }
                }
            }
            score += p.color == .white ? v : -v
        }
        return pos.turn == .white ? score : -score
    }

    static func orderScore(_ m: Move, _ pos: Position) -> Int {
        var s = 0
        if let target = pos.sq[m.to] {
            let mover = pos.sq[m.from]?.kind.rawValue ?? 0
            s += 10 * values[target.kind.rawValue] - values[mover]
        }
        if m.promotion != nil { s += 800 }
        return s
    }

    static func negamax(_ pos: Position, depth: Int, alpha: Int, beta: Int) -> Int {
        if depth <= 0 { return evaluate(pos) }
        var moves = pos.legalMoves(pos.turn)
        if moves.isEmpty {
            if let k = pos.kingSquare(pos.turn), pos.isAttacked(k, by: pos.turn.opposite) {
                return -100_000 - depth
            }
            return 0
        }
        moves.sort { orderScore($0, pos) > orderScore($1, pos) }
        var a = alpha
        for m in moves {
            var child = pos
            child.apply(m)
            let s = -negamax(child, depth: depth - 1, alpha: -beta, beta: -a)
            if s >= beta { return s }
            if s > a { a = s }
        }
        return a
    }

    static func bestMove(_ pos: Position, difficulty: Difficulty) -> Move? {
        var moves = pos.legalMoves(pos.turn)
        if moves.isEmpty { return nil }
        moves.shuffle()
        moves.sort { orderScore($0, pos) > orderScore($1, pos) }

        let noise = difficulty.noise
        var best = moves[0]
        var bestScore = Int.min
        var alpha = -1_000_000
        for m in moves {
            var child = pos
            child.apply(m)
            var s = -negamax(child, depth: difficulty.depth - 1, alpha: -1_000_000, beta: -alpha)
            if noise > 0 { s += Int.random(in: 0...noise) }
            if s > bestScore {
                bestScore = s
                best = m
            }
            if noise == 0 { alpha = max(alpha, s) }
        }
        return best
    }
}
