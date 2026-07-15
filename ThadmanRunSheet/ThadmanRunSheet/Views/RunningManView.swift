import SwiftUI

/// A little runner who jogs across the screen, turns around, and jogs back.
/// Lives on the empty run sheet as a nudge to get building.
struct RunningManView: View {
    var travel: CGFloat = 110
    var period: Double = 5.0

    var body: some View {
        TimelineView(.animation) { context in
            let time = context.date.timeIntervalSinceReferenceDate
            let phase = time.truncatingRemainder(dividingBy: period) / period
            let runningRight = phase < 0.5
            // Triangle wave 0 -> 1 -> 0 over one period, eased at the turnarounds.
            let progress = runningRight ? phase * 2 : (1 - phase) * 2
            let eased = 0.5 - 0.5 * cos(progress * .pi)
            let x = (eased - 0.5) * 2 * travel
            // Small vertical bob to sell the stride.
            let bob = -abs(sin(time * 6)) * 3

            Image(systemName: "figure.run")
                .font(.system(size: 60))
                .foregroundStyle(Color.accentColor)
                .scaleEffect(x: runningRight ? 1 : -1, y: 1)
                .offset(x: x, y: bob)
        }
        .accessibilityLabel("A running figure")
    }
}

#Preview {
    RunningManView()
}
