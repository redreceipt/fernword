import Foundation
import Observation

@MainActor @Observable
final class Game {
    enum Outcome {
        case found, bonus, repeated, wrong
    }

    struct Attempt: Equatable {
        let id = UUID()
        let word: String
        let outcome: Outcome
    }

    struct Tile: Identifiable, Equatable {
        let id: Int
        let letter: Character
    }

    private struct Progress: Codable {
        var number = 0
        var revealed: Set<Cell> = []
    }

    private(set) var level: Level
    private(set) var grid: [Cell: Character]
    private(set) var tiles: [Tile]
    private(set) var selection: [Tile] = []
    private(set) var attempt: Attempt?
    private var foundBonus: Set<String> = []
    private var progress: Progress {
        didSet { defaults.set(try? JSONEncoder().encode(progress), forKey: Self.key) }
    }

    private let defaults: UserDefaults
    private static let key = "progress"

    /// Zero-based, and keeps counting when the levels wrap around.
    var number: Int { progress.number }
    var revealed: Set<Cell> { progress.revealed }
    var word: String { String(selection.map(\.letter)) }
    var isComplete: Bool { revealed.count == grid.count }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        var progress = defaults.data(forKey: Self.key)
            .flatMap { try? JSONDecoder().decode(Progress.self, from: $0) } ?? Progress()
        let level = Self.level(progress.number)
        let grid = level.grid
        progress.revealed.formIntersection(grid.keys)
        self.progress = progress
        self.level = level
        self.grid = grid
        tiles = Self.tiles(level)
    }

    /// Adds a letter to the word, or takes the last one back when the finger returns to the letter before it.
    func touch(_ tile: Tile) {
        guard !isComplete else { return }
        if selection.dropLast().last == tile {
            selection.removeLast()
        } else if !selection.contains(tile) {
            attempt = nil
            selection.append(tile)
        }
    }

    func submit() {
        let word = word
        selection = []
        guard word.count > 1 else { return }

        let outcome: Outcome
        if let match = level.words.first(where: { $0.text == word }) {
            outcome = isFound(match) ? .repeated : .found
            progress.revealed.formUnion(match.cells)
        } else if level.bonus.contains(word) {
            outcome = foundBonus.insert(word).inserted ? .bonus : .repeated
        } else {
            outcome = .wrong
        }
        attempt = Attempt(word: word, outcome: outcome)
    }

    func clearAttempt() {
        attempt = nil
    }

    func shuffle() {
        let before = tiles
        while tiles == before { tiles.shuffle() }
    }

    func hint() {
        guard let cell = level.words.lazy.flatMap(\.cells).first(where: { !self.revealed.contains($0) }) else { return }
        progress.revealed.insert(cell)
    }

    func advance() {
        progress = Progress(number: number + 1)
        level = Self.level(number)
        grid = level.grid
        tiles = Self.tiles(level)
        selection = []
        attempt = nil
        foundBonus = []
    }

    func isFound(_ word: Level.Word) -> Bool {
        revealed.isSuperset(of: word.cells)
    }

    private static func level(_ number: Int) -> Level {
        Level.all[number % Level.all.count]
    }

    private static func tiles(_ level: Level) -> [Tile] {
        level.letters.enumerated().map { Tile(id: $0, letter: $1) }
    }
}
