import Foundation

struct Cell: Hashable, Codable {
    let x: Int
    let y: Int
}

struct Level: Decodable {
    struct Word: Decodable {
        let text: String
        let x: Int
        let y: Int
        let down: Bool

        var cells: [Cell] {
            text.indices.enumerated().map { i, _ in
                Cell(x: down ? x : x + i, y: down ? y + i : y)
            }
        }
    }

    let letters: String
    let words: [Word]
    let bonus: Set<String>

    var grid: [Cell: Character] {
        Dictionary(words.flatMap { zip($0.cells, $0.text) }, uniquingKeysWith: { first, _ in first })
    }

    static let all: [Level] = {
        let url = Bundle.main.url(forResource: "levels", withExtension: "json")!
        return try! JSONDecoder().decode([Level].self, from: Data(contentsOf: url))
    }()
}
