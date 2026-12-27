import SwiftUI

struct GameView: View {
    let game: Game

    var body: some View {
        GeometryReader { geo in
            let wide = geo.size.width > geo.size.height
            let layout = wide ? AnyLayout(HStackLayout(spacing: 24)) : AnyLayout(VStackLayout(spacing: 16))
            let wheel = min(wide ? geo.size.width * 0.42 : geo.size.height * 0.42, geo.size.width - 48, geo.size.height - 120, 480)

            layout {
                GridView(game: game)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                VStack(spacing: 16) {
                    WordPill(game: game)
                    WheelView(game: game)
                        .overlay(alignment: .bottomLeading) {
                            RoundButton(title: "Shuffle", symbol: "shuffle") {
                                withAnimation(.spring(duration: 0.4)) { game.shuffle() }
                            }
                        }
                        .overlay(alignment: .bottomTrailing) {
                            RoundButton(title: "Hint", symbol: "lightbulb.fill") {
                                withAnimation(.bouncy) { game.hint() }
                            }
                        }
                        .frame(width: wheel, height: wheel)
                }
            }
            .padding(24)
            .padding(.top, 24)
            .overlay(alignment: .top) {
                Text("Level \(game.number + 1)")
                    .font(.system(.title3, design: .rounded, weight: .semibold))
                    .foregroundStyle(.white)
                    .shadow(radius: 3)
                    .padding(.top, 12)
            }
        }
        .background { SceneryView(number: game.number).ignoresSafeArea() }
        .animation(.bouncy, value: game.isComplete)
        .task(id: game.isComplete) {
            guard game.isComplete, (try? await Task.sleep(for: .seconds(1.8))) != nil else { return }
            withAnimation(.easeInOut(duration: 0.6)) { game.advance() }
        }
    }
}

/// The word being spelled, then briefly how it went.
private struct WordPill: View {
    let game: Game

    private var text: String {
        guard let attempt = game.attempt else { return game.word }
        return attempt.outcome == .bonus ? "\(attempt.word)  +bonus" : attempt.word
    }

    private var color: Color {
        switch game.attempt?.outcome {
        case .bonus, .repeated: .honey
        case .wrong: .white.opacity(0.6)
        case .found, nil: .cream
        }
    }

    var body: some View {
        Text(text.isEmpty ? " " : text)
            .font(.system(size: 34, weight: .bold, design: .rounded))
            .foregroundStyle(Color.fern)
            .padding(.horizontal, 24)
            .padding(.vertical, 6)
            .background(color, in: .capsule)
            .opacity(text.isEmpty ? 0 : 1)
            .keyframeAnimator(initialValue: 0.0, trigger: game.attempt?.outcome == .wrong) { view, x in
                view.offset(x: x)
            } keyframes: { _ in
                KeyframeTrack {
                    let distance = game.attempt?.outcome == .wrong ? 10.0 : 0
                    CubicKeyframe(distance, duration: 0.07)
                    CubicKeyframe(-distance, duration: 0.1)
                    CubicKeyframe(distance, duration: 0.1)
                    CubicKeyframe(0, duration: 0.07)
                }
            }
            .task(id: game.attempt) {
                guard game.attempt != nil, (try? await Task.sleep(for: .seconds(1))) != nil else { return }
                withAnimation { game.clearAttempt() }
            }
            // VoiceOver can't swipe across the wheel, so letters are tapped and submitted here.
            .accessibilityLabel(text.isEmpty ? "No letters chosen" : text)
            .accessibilityHint("Double tap to submit")
            .accessibilityAction { withAnimation(.bouncy) { game.submit() } }
    }
}

private struct RoundButton: View {
    let title: String
    let symbol: String
    let action: () -> Void

    var body: some View {
        Button(title, systemImage: symbol, action: action)
            .labelStyle(.iconOnly)
            .font(.system(size: 26, weight: .semibold))
            .foregroundStyle(Color.fern)
            .frame(width: 68, height: 68)
            .background(Color.cream, in: .circle)
            .contentShape(.circle)
            .hoverEffect()
            .shadow(color: .black.opacity(0.2), radius: 4, y: 2)
    }
}
