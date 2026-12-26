import SwiftUI

/// Subtle Islamic 8-point geometric star overlay drawn natively with SwiftUI Canvas.
struct GeometricPatternView: View {
    var tint: Color = Color(hex: "#D8B36A")
    var opacity: Double = 0.09

    var body: some View {
        Canvas { context, size in
            let step: CGFloat = 64
            let cols = Int(ceil(size.width / step)) + 1
            let rows = Int(ceil(size.height / step)) + 1

            for row in 0...rows {
                for col in 0...cols {
                    let cx = CGFloat(col) * step + (row.isMultiple(of: 2) ? 0 : step / 2)
                    let cy = CGFloat(row) * step
                    let star = starPath(center: CGPoint(x: cx, y: cy), radius: 18)
                    context.stroke(star, with: .color(tint.opacity(opacity)), lineWidth: 0.8)
                }
            }
        }
        .allowsHitTesting(false)
    }

    private func starPath(center: CGPoint, radius: CGFloat) -> Path {
        var path = Path()
        let half = radius * 0.72
        for angle in [0.0, .pi / 4.0] {
            var rectPath = Path()
            let corners: [CGPoint] = [
                CGPoint(x: -half, y: -half),
                CGPoint(x: half, y: -half),
                CGPoint(x: half, y: half),
                CGPoint(x: -half, y: half)
            ]
            for (index, pt) in corners.enumerated() {
                let rx = pt.x * CGFloat(cos(angle)) - pt.y * CGFloat(sin(angle)) + center.x
                let ry = pt.x * CGFloat(sin(angle)) + pt.y * CGFloat(cos(angle)) + center.y
                if index == 0 {
                    rectPath.move(to: CGPoint(x: rx, y: ry))
                } else {
                    rectPath.addLine(to: CGPoint(x: rx, y: ry))
                }
            }
            rectPath.closeSubpath()
            path.addPath(rectPath)
        }
        return path
    }
}
