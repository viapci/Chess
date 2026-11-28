import Foundation
import SwiftUI

@MainActor
final class GameStore: ObservableObject {
    @Published private(set) var coins: Int
    @Published private(set) var inventory: [Int: Int]
    @Published private(set) var packsOpened: Int
    @Published private(set) var chessSet: Rarity = .common
    @Published private(set) var chessWins: Int = 0

    private let saveKey = "vaultling.save.v2"

    private struct Save: Codable {
        var coins: Int
        var inventory: [Int: Int]
        var packsOpened: Int
        var chessSet: Int?
        var chessWins: Int?
    }

    init() {
        if let data = UserDefaults.standard.data(forKey: saveKey),
           let s = try? JSONDecoder().decode(Save.self, from: data) {
            coins = s.coins
            inventory = s.inventory
            packsOpened = s.packsOpened
            chessSet = Rarity(rawValue: s.chessSet ?? 0) ?? .common
            chessWins = s.chessWins ?? 0
        } else {
            coins = 300
            inventory = [:]
            packsOpened = 0
        }
    }

    func canAfford(_ pack: PackType) -> Bool { coins >= pack.price }
    func count(of card: CardDef) -> Int { inventory[card.id] ?? 0 }
    func extras(of card: CardDef) -> Int { max(0, count(of: card) - 1) }
    var uniqueOwned: Int { inventory.values.filter { $0 > 0 }.count }

    var totalExtrasValue: Int {
        Catalog.all.reduce(0) { $0 + extras(of: $1) * $1.rarity.sellValue }
    }

    /// Do you own this piece in this material?
    func owns(_ piece: Piece, in rarity: Rarity) -> Bool {
        (inventory[rarity.rawValue * 6 + piece.rawValue] ?? 0) > 0
    }

    /// How many of the 6 pieces of a material you own.
    func setProgress(_ rarity: Rarity) -> Int {
        Piece.allCases.filter { owns($0, in: rarity) }.count
    }

    func selectChessSet(_ rarity: Rarity) {
        chessSet = rarity
        save()
    }

    func finishChess(win: Bool, reward: Int) {
        if win { chessWins += 1 }
        coins += reward
        save()
    }

    func open(_ pack: PackType) -> [PulledCard]? {
        guard coins >= pack.price else { return nil }
        coins -= pack.price
        var result: [PulledCard] = []
        for card in pack.roll() {
            let isNew = (inventory[card.id] ?? 0) == 0
            inventory[card.id, default: 0] += 1
            result.append(PulledCard(card: card, isNew: isNew))
        }
        packsOpened += 1
        save()
        return result
    }

    func earn(_ amount: Int) {
        coins += amount
        save()
    }

    func sellExtras(of card: CardDef) {
        let n = extras(of: card)
        guard n > 0 else { return }
        inventory[card.id] = 1
        coins += n * card.rarity.sellValue
        save()
    }

    func sellAllExtras() {
        for card in Catalog.all { sellExtras(of: card) }
    }

    private func save() {
        let s = Save(coins: coins, inventory: inventory, packsOpened: packsOpened,
                     chessSet: chessSet.rawValue, chessWins: chessWins)
        if let data = try? JSONEncoder().encode(s) {
            UserDefaults.standard.set(data, forKey: saveKey)
        }
    }
}
