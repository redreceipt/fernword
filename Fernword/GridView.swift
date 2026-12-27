import SwiftUI

struct GridView: View {
    let game: Game

    var body: some View {
        let cells = game.grid.keys.sorted { ($0.y, $0.x) < ($1.y, $1.x) }
        let columns = CGFloat((cells.map(\.x).max() ?? 0) + 1)
        let rows = CGFloat((cells.map(\.y).max() ?? 0) + 1)

        GeometryReader { geo in
            let side = min(geo.size.width / columns, geo.size.height / rows, 88)
            let left = (geo.size.width - side * columns) / 2
            let top = (geo.size.height - side * rows) / 2

            ForEach(cells, id: \.self) { cell in
                CellView(letter: game.revealed.contains(cell) ? game.grid[cell] : nil, side: side)
                    .position(
                        x: left + side * (CGFloat(cell.x) + 0.5),
                        y: top + side * (CGFloat(cell.y) + 0.5)
                    )
            }
        }
        .id(game.number)
        .transition(.opacity)
        .accessibilityRepresentation {
            VStack {
                ForEach(game.level.words, id: \.text) { word in
                    Text(description(of: word))
                }
            }
        }
    }

    private func description(of word: Level.Word) -> String {
        let letters = zip(word.cells, word.text).map { game.revealed.contains($0) ? String($1) : "blank" }
        return "\(word.down ? "Down" : "Across"): \(game.isFound(word) ? word.text : letters.joined(separator: ", "))"
    }
}

private struct CellView: View {
    let letter: Character?
    let side: CGFloat

    var body: some View {
        RoundedRectangle(cornerRadius: side * 0.18)
            .fill(letter == nil ? Color.white.opacity(0.35) : .cream)
            .stroke(.white.opacity(0.7), lineWidth: 1.5)
            .overlay {
                if let letter {
                    Text(String(letter))
                        .font(.system(size: side * 0.6, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.fern)
                        .transition(.scale(scale: 0.2).combined(with: .opacity))
                }
            }
            .frame(width: side * 0.92, height: side * 0.92)
    }
}
