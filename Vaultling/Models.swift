import SwiftUI

// MARK: - Rarity = material style

enum Rarity: Int, CaseIterable, Codable, Comparable {
    case common, uncommon, rare, epic, legendary

    static func < (l: Rarity, r: Rarity) -> Bool { l.rawValue < r.rawValue }

    var title: String { ["Common", "Uncommon", "Rare", "Epic", "Legendary"][rawValue] }
    var styleName: String { ["Wooden", "Marble", "Golden", "Crystal", "Cosmic"][rawValue] }
    /// Virtual coins you get for selling a duplicate.
    var sellValue: Int { [5, 15, 60, 250, 1200][rawValue] }

    var color: Color {
        switch self {
        case .common: return rgb(0.85, 0.6, 0.35)
        case .uncommon: return rgb(0.8, 0.85, 0.95)
        case .rare: return Theme.gold
        case .epic: return rgb(0.4, 0.9, 1.0)
        case .legendary: return rgb(1.0, 0.45, 0.9)
        }
    }
}

struct PieceStyle {
    let bg: [Color]
    let piece: [Color]
    let outline: Color
    let accent: Color
    let squareLight: Color
    let squareDark: Color
    let border: [Color]
}

extension Rarity {
    var style: PieceStyle {
        switch self {
        case .common: // Wood
            return PieceStyle(
                bg: [rgb(0.42, 0.27, 0.15), rgb(0.16, 0.09, 0.05)],
                piece: [rgb(0.93, 0.74, 0.47), rgb(0.66, 0.43, 0.22), rgb(0.45, 0.27, 0.12)],
                outline: rgb(0.2, 0.1, 0.04), accent: rgb(0.85, 0.6, 0.35),
                squareLight: rgb(0.9, 0.72, 0.5), squareDark: rgb(0.45, 0.28, 0.15),
                border: [rgb(0.85, 0.6, 0.35), rgb(0.5, 0.3, 0.15), rgb(0.85, 0.6, 0.35)])
        case .uncommon: // Marble
            return PieceStyle(
                bg: [rgb(0.5, 0.53, 0.62), rgb(0.14, 0.15, 0.22)],
                piece: [.white, rgb(0.84, 0.86, 0.92), rgb(0.6, 0.63, 0.74)],
                outline: rgb(0.22, 0.24, 0.32), accent: rgb(0.8, 0.85, 0.95),
                squareLight: rgb(0.92, 0.93, 0.97), squareDark: rgb(0.35, 0.38, 0.48),
                border: [rgb(0.92, 0.94, 1), rgb(0.5, 0.54, 0.66), rgb(0.92, 0.94, 1)])
        case .rare: // Gold
            return PieceStyle(
                bg: [rgb(0.5, 0.33, 0.06), rgb(0.1, 0.06, 0.01)],
                piece: [rgb(1, 0.96, 0.65), rgb(0.98, 0.78, 0.25), rgb(0.7, 0.42, 0.05)],
                outline: rgb(0.3, 0.17, 0), accent: Theme.gold,
                squareLight: rgb(0.98, 0.82, 0.4), squareDark: rgb(0.4, 0.25, 0.03),
                border: [rgb(1, 0.92, 0.5), rgb(0.8, 0.5, 0.1), rgb(1, 0.92, 0.5)])
        case .epic: // Crystal
            return PieceStyle(
                bg: [rgb(0.07, 0.38, 0.55), rgb(0.02, 0.04, 0.18)],
                piece: [rgb(0.9, 1, 1), rgb(0.45, 0.85, 1), rgb(0.45, 0.4, 1)],
                outline: rgb(0.03, 0.12, 0.35), accent: rgb(0.4, 0.9, 1),
                squareLight: rgb(0.5, 0.9, 1), squareDark: rgb(0.05, 0.2, 0.45),
                border: [rgb(0.6, 1, 1), rgb(0.5, 0.4, 1), rgb(0.6, 1, 1)])
        case .legendary: // Cosmic
            return PieceStyle(
                bg: [rgb(0.3, 0.05, 0.45), rgb(0.02, 0, 0.1)],
                piece: [rgb(1, 0.8, 1), rgb(0.8, 0.4, 1), rgb(0.3, 0.5, 1), rgb(0.2, 0.9, 0.9)],
                outline: rgb(0.12, 0.02, 0.25), accent: rgb(1, 0.5, 0.9),
                squareLight: rgb(0.7, 0.4, 1), squareDark: rgb(0.12, 0.03, 0.3),
                border: [.pink, .orange, .yellow, .green, .cyan, .purple, .pink])
        }
    }
}

// MARK: - Cards

enum Piece: Int, CaseIterable {
    case pawn, knight, bishop, rook, queen, king

    var name: String { ["Pawn", "Knight", "Bishop", "Rook", "Queen", "King"][rawValue] }
    // \u{FE0E} forces text (not emoji) presentation so the gradient fill applies.
    var glyph: String {
        ["♟\u{FE0E}", "♞\u{FE0E}", "♝\u{FE0E}", "♜\u{FE0E}", "♛\u{FE0E}", "♚\u{FE0E}"][rawValue]
    }
    /// Relative pull weight inside a rarity: kings are the hardest to find.
    var weight: Double { [30, 20, 20, 15, 10, 5][rawValue] }
}

struct CardDef: Identifiable, Hashable {
    let id: Int
    let piece: Piece
    let rarity: Rarity

    var name: String { "\(rarity.styleName) \(piece.name)" }
}

struct PulledCard: Identifiable {
    let id = UUID()
    let card: CardDef
    let isNew: Bool
}

struct OpeningSession: Identifiable {
    let id = UUID()
    let pack: PackType
    let cards: [PulledCard]
}

enum Catalog {
    /// 6 pieces x 5 styles = 30 cards.
    static let all: [CardDef] = Rarity.allCases.flatMap { r in
        Piece.allCases.map { p in CardDef(id: r.rawValue * 6 + p.rawValue, piece: p, rarity: r) }
    }

    static func draw(weights: [Rarity: Double], minimum: Rarity) -> CardDef {
        let eligible = Rarity.allCases.filter { $0 >= minimum && (weights[$0] ?? 0) > 0 }
        let total = eligible.reduce(0.0) { $0 + (weights[$1] ?? 0) }
        var roll = Double.random(in: 0..<total)
        var chosen = eligible.last ?? .common
        for r in eligible {
            let w = weights[r] ?? 0
            if roll < w { chosen = r; break }
            roll -= w
        }
        let pool = all.filter { $0.rarity == chosen }
        var pieceRoll = Double.random(in: 0..<pool.reduce(0.0) { $0 + $1.piece.weight })
        for c in pool {
            if pieceRoll < c.piece.weight { return c }
            pieceRoll -= c.piece.weight
        }
        return pool[0]
    }
}

// MARK: - Packs

struct PackType: Identifiable {
    let id: String
    let name: String
    let tagline: String
    let price: Int
    let cardCount: Int
    let guaranteedMin: Rarity   // applies to the last card
    let weights: [Rarity: Double]
    let colors: [Color]
    let symbol: String

    func chance(_ r: Rarity) -> Double {
        let total = weights.values.reduce(0, +)
        return (weights[r] ?? 0) / total * 100
    }

    func roll() -> [CardDef] {
        (0..<cardCount).map { i in
            let minimum: Rarity = (i == cardCount - 1) ? guaranteedMin : .common
            return Catalog.draw(weights: weights, minimum: minimum)
        }
    }

    static let all: [PackType] = [
        PackType(id: "pawn", name: "Pawn Pack", tagline: "Cheap and cheerful.",
                 price: 100, cardCount: 3, guaranteedMin: .common,
                 weights: [.common: 70, .uncommon: 23, .rare: 6, .epic: 0.9, .legendary: 0.1],
                 colors: [rgb(0.7, 0.45, 0.25), rgb(0.35, 0.2, 0.1)], symbol: "checkerboard.rectangle"),
        PackType(id: "knight", name: "Knight Pack", tagline: "Last card is Golden or better.",
                 price: 450, cardCount: 5, guaranteedMin: .rare,
                 weights: [.common: 55, .uncommon: 30, .rare: 12, .epic: 2.7, .legendary: 0.3],
                 colors: [rgb(0.9, 0.7, 0.2), rgb(0.5, 0.3, 0.05)], symbol: "shield.fill"),
        PackType(id: "royal", name: "Royal Pack", tagline: "Last card is Crystal or better.",
                 price: 2000, cardCount: 5, guaranteedMin: .epic,
                 weights: [.common: 30, .uncommon: 35, .rare: 25, .epic: 8.5, .legendary: 1.5],
                 colors: [rgb(0.7, 0.3, 1), rgb(0.2, 0.3, 0.9)], symbol: "crown.fill"),
    ]
}
