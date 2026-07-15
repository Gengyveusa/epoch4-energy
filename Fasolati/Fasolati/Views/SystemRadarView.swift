import SwiftUI

/// The systemic risk radar (idea #4): a body-system web where each spoke lights
/// up with the current oral signal's reach into that system. Built with Canvas
/// so it's self-contained and shareable.
struct SystemRadarView: View {
    /// system label -> score 0...1
    let scores: [(label: String, score: Double)]

    var body: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let radius = min(size.width, size.height) / 2 - 28
            let count = max(scores.count, 3)

            // Concentric grid rings.
            for ring in 1...4 {
                let r = radius * CGFloat(ring) / 4
                var path = Path()
                for i in 0..<count {
                    let angle = angleFor(i, count: count)
                    let point = CGPoint(x: center.x + r * cos(angle), y: center.y + r * sin(angle))
                    if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
                }
                path.closeSubpath()
                context.stroke(path, with: .color(.gray.opacity(0.18)), lineWidth: 1)
            }

            // Spokes.
            for i in 0..<count {
                let angle = angleFor(i, count: count)
                var spoke = Path()
                spoke.move(to: center)
                spoke.addLine(to: CGPoint(x: center.x + radius * cos(angle), y: center.y + radius * sin(angle)))
                context.stroke(spoke, with: .color(.gray.opacity(0.18)), lineWidth: 1)
            }

            // Score polygon.
            var shape = Path()
            for (i, entry) in scores.enumerated() {
                let angle = angleFor(i, count: count)
                let r = radius * CGFloat(max(0.04, entry.score))
                let point = CGPoint(x: center.x + r * cos(angle), y: center.y + r * sin(angle))
                if i == 0 { shape.move(to: point) } else { shape.addLine(to: point) }
            }
            shape.closeSubpath()
            context.fill(shape, with: .color(.accentColor.opacity(0.28)))
            context.stroke(shape, with: .color(.accentColor), lineWidth: 2)

            // Vertex dots + labels.
            for (i, entry) in scores.enumerated() {
                let angle = angleFor(i, count: count)
                let r = radius * CGFloat(max(0.04, entry.score))
                let point = CGPoint(x: center.x + r * cos(angle), y: center.y + r * sin(angle))
                context.fill(
                    Path(ellipseIn: CGRect(x: point.x - 3, y: point.y - 3, width: 6, height: 6)),
                    with: .color(.accentColor)
                )

                let labelPoint = CGPoint(x: center.x + (radius + 16) * cos(angle),
                                         y: center.y + (radius + 16) * sin(angle))
                let text = Text(entry.label).font(.caption2).foregroundColor(.secondary)
                context.draw(text, at: labelPoint, anchor: anchorFor(angle))
            }
        }
        .frame(height: 260)
        .accessibilityLabel("Systemic radar showing how today's oral signals reach body systems")
    }

    private func angleFor(_ index: Int, count: Int) -> CGFloat {
        -.pi / 2 + 2 * .pi * CGFloat(index) / CGFloat(count)
    }

    private func anchorFor(_ angle: CGFloat) -> UnitPoint {
        let x = cos(angle)
        if x > 0.3 { return .leading }
        if x < -0.3 { return .trailing }
        return .center
    }
}
