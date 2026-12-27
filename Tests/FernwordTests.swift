import Foundation
import Testing
@testable import Fernword

@MainActor
struct GameTests {
    private let defaults: UserDefaults

    init() {
        let suite = UUID().uuidString
        defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
    }

    private func spell(_ word: String, in game: Game) {
        for letter in word {
            game.touch(game.tiles.first { $0.letter == letter && !game.selection.contains($0) }!)
        }
        game.submit()
    }

    @Test func findingEveryWordCompletesTheLevel() {
        let game = Game(defaults: defaults)
        for word in game.level.words {
            #expect(!game.isComplete)
            spell(word.text, in: game)
            #expect(game.attempt?.outcome == .found)
        }
        #expect(game.isComplete)
        game.advance()
        #expect(game.number == 1)
        #expect(game.revealed.isEmpty)
    }

    @Test func repeatedAndWrongWordsRevealNothing() {
        let game = Game(defaults: defaults)
        let word = game.level.words[0].text
        spell(word, in: game)
        let revealed = game.revealed
        spell(word, in: game)
        #expect(game.attempt?.outcome == .repeated)
        spell(String(word.prefix(2)), in: game)
        #expect(game.attempt?.outcome == .wrong)
        #expect(game.revealed == revealed)
    }

    @Test func slidingBackRemovesTheLastLetter() {
        let game = Game(defaults: defaults)
        game.touch(game.tiles[0])
        game.touch(game.tiles[1])
        game.touch(game.tiles[0])
        #expect(game.selection == [game.tiles[0]])
        game.submit()
        #expect(game.attempt == nil)
    }

    @Test func hintsAloneCanFinishALevel() {
        let game = Game(defaults: defaults)
        for _ in game.grid { game.hint() }
        #expect(game.isComplete)
    }

    @Test func progressSurvivesRelaunch() {
        let game = Game(defaults: defaults)
        game.advance()
        game.hint()
        let relaunched = Game(defaults: defaults)
        #expect(relaunched.number == 1)
        #expect(relaunched.revealed == game.revealed)
    }
}

struct LevelTests {
    @Test func everyLevelIsAValidCrossword() {
        #expect(Level.all.count == 1000)
        for level in Level.all {
            let grid = level.grid
            for word in level.words {
                #expect(canSpell(word.text, from: level.letters), "\(word.text) from \(level.letters)")
                #expect(zip(word.cells, word.text).allSatisfy { grid[$0] == $1 }, "\(word.text) clashes in \(level.letters)")
            }
            for word in level.bonus {
                #expect(canSpell(word, from: level.letters), "\(word) from \(level.letters)")
            }
            // Every run of letters on the board is an intended word.
            #expect(runs(in: grid) == level.words.map(\.text).sorted(), "stray letters in \(level.letters)")
        }
    }

    private func canSpell(_ word: String, from letters: String) -> Bool {
        var left = Array(letters)
        return word.allSatisfy { letter in
            left.firstIndex(of: letter).map { left.remove(at: $0) } != nil
        }
    }

    private func runs(in grid: [Cell: Character]) -> [String] {
        var words: [String] = []
        for (dx, dy) in [(1, 0), (0, 1)] {
            for start in grid.keys where grid[Cell(x: start.x - dx, y: start.y - dy)] == nil {
                var word = ""
                var cell = start
                while let letter = grid[cell] {
                    word.append(letter)
                    cell = Cell(x: cell.x + dx, y: cell.y + dy)
                }
                if word.count > 1 { words.append(word) }
            }
        }
        return words.sorted()
    }
}
