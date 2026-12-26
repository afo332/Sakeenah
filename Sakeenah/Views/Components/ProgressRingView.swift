import SwiftUI

/// Reusable animated circular progress ring used in Home dashboard and Tasbeeh counter.
struct ProgressRingView: View {
    var progress: Double
    var lineWidth: CGFloat = 10
    var trackColor: Color = SakeenahTheme.emeraldSoft
    var progressColor: Color = SakeenahTheme.emerald

    private var clamped: Double {
        min(1.0, max(0.0, progress))
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(trackColor, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))

            Circle()
                .trim(from: 0, to: clamped)
                .stroke(
                    progressColor,
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.spring(response: 0.45, dampingFraction: 0.8), value: clamped)
        }
    }
}
