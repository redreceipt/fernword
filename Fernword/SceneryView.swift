import SwiftUI

/// A forest drawn from the level number, so there are no images to ship.
struct SceneryView: View {
    let number: Int

    var body: some View {
        Canvas { context, size in
            var random = Seeded(state: UInt64(number) &+ 7)
            // Each level drifts to a new time of day.
            let hue = (0.36 + Double(number) * 0.137).truncatingRemainder(dividingBy: 0.42) + 0.30
            let frame = CGRect(origin: .zero, size: size)

            context.fill(Path(frame), with: .linearGradient(
                Gradient(colors: [
                    Color(hue: hue + 0.08, saturation: 0.50, brightness: 0.72),
                    Color(hue: hue, saturation: 0.22, brightness: 0.96),
                ]),
                startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height * 0.7)
            ))

            for layer in 0..<4 {
                let depth = Double(layer) / 3
                let color = Color(hue: hue, saturation: 0.30 + depth * 0.32, brightness: 0.74 - depth * 0.44)
                let base = size.height * (0.40 + depth * 0.34)
                let phase = Double.random(in: 0...(2 * .pi), using: &random)
                let ridge = { (x: Double) in
                    base + sin(x / size.width * 5 + phase) * size.height * 0.035
                        + sin(x / size.width * 11 + phase * 2) * size.height * 0.012
                }

                var hill = Path()
                hill.move(to: CGPoint(x: 0, y: size.height))
                for x in stride(from: 0, through: size.width + 8, by: 8) {
                    hill.addLine(to: CGPoint(x: x, y: ridge(x)))
                }
                hill.addLine(to: CGPoint(x: size.width, y: size.height))
                context.fill(hill, with: .color(color))

                let height = size.height * (0.05 + depth * 0.09)
                var x = 0.0
                while x < size.width + height {
                    let tall = height * .random(in: 0.7...1.25, using: &random)
                    context.fill(pine(at: CGPoint(x: x, y: ridge(x) + tall * 0.12), height: tall), with: .color(color))
                    x += height * .random(in: 0.22...0.62, using: &random)
                }
            }
        }
        .id(number)
        .transition(.opacity)
        .accessibilityHidden(true)
    }

    private func pine(at foot: CGPoint, height: Double) -> Path {
        var path = Path()
        for tier in 0..<3 {
            let top = foot.y - height * (1 - Double(tier) * 0.26)
            let bottom = top + height * 0.48
            let half = height * (0.13 + Double(tier) * 0.06)
            path.move(to: CGPoint(x: foot.x, y: top))
            path.addLine(to: CGPoint(x: foot.x + half, y: bottom))
            path.addLine(to: CGPoint(x: foot.x - half, y: bottom))
            path.closeSubpath()
        }
        return path
    }
}

/// SplitMix64, because the system generator can't be seeded.
private struct Seeded: RandomNumberGenerator {
    var state: UInt64

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
