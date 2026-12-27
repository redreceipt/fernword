import SwiftUI

struct WheelView: View {
    let game: Game
    // Resets itself even when the system cancels the swipe.
    @GestureState private var finger: CGPoint?

    var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            let tileSide = side * 0.24

            ZStack {
                Circle()
                    .fill(Color.fern.opacity(0.55))
                    .stroke(.white.opacity(0.35), lineWidth: 2)

                Path { path in
                    path.addLines(game.selection.map { center(of: $0, in: side) } + (finger.map { [$0] } ?? []))
                }
                .stroke(Color.honey, style: StrokeStyle(lineWidth: side * 0.035, lineCap: .round, lineJoin: .round))
                .opacity(game.selection.isEmpty ? 0 : 1)

                ForEach(game.tiles) { tile in
                    let selected = game.selection.contains(tile)
                    Text(String(tile.letter))
                        .font(.system(size: tileSide * 0.68, weight: .heavy, design: .rounded))
                        .foregroundStyle(selected ? Color.fern : .cream)
                        .frame(width: tileSide, height: tileSide)
                        .background(selected ? Color.honey : .clear, in: .circle)
                        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
                        .accessibilityAction { game.touch(tile) }
                        .position(center(of: tile, in: side))
                }
                .opacity(game.isComplete ? 0 : 1)

                if game.isComplete {
                    Text("Lovely!")
                        .font(.system(size: side * 0.2, weight: .heavy, design: .rounded))
                        .foregroundStyle(Color.cream)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .contentShape(.circle)
            .gesture(
                DragGesture(minimumDistance: 0)
                    .updating($finger) { value, finger, _ in finger = value.location }
            )
            .onChange(of: finger) { _, finger in
                guard let finger else {
                    withAnimation(.bouncy) { game.submit() }
                    return
                }
                if let tile = game.tiles.first(where: { distance(center(of: $0, in: side), finger) < tileSide * 0.5 }) {
                    game.touch(tile)
                }
            }
        }
    }

    private func center(of tile: Game.Tile, in side: CGFloat) -> CGPoint {
        let index = game.tiles.firstIndex(of: tile) ?? 0
        let angle = Double(index) / Double(game.tiles.count) * 2 * .pi - .pi / 2
        return CGPoint(x: side / 2 + cos(angle) * side * 0.34, y: side / 2 + sin(angle) * side * 0.34)
    }

    private func distance(_ a: CGPoint, _ b: CGPoint) -> CGFloat {
        hypot(a.x - b.x, a.y - b.y)
    }
}
