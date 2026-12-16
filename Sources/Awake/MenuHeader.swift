import SwiftUI
import AppKit

private struct Wave: View {
    let running: Bool
    @Environment(\.accessibilityReduceMotion) private var reduce
    var body: some View {
        TimelineView(.animation(minimumInterval: 1/24, paused: !running || reduce)) { tick in
            Canvas { context, size in
                let t = running && !reduce ? sin(tick.date.timeIntervalSinceReferenceDate * 1.6) : 0
                let w = size.width
                for i in 0...13 {
                    let k = CGFloat(i) / 13
                    var path = Path()
                    path.move(to: CGPoint(x: 0, y: 22 + k * 5))
                    path.addCurve(to: CGPoint(x: w, y: 19 + k * 9),
                        control1: CGPoint(x: w * 0.39, y: 19 + 55 * k + t * 9),
                        control2: CGPoint(x: w * 0.66, y: -34 + 70 * (1-k) - t * 15))
                    context.stroke(path, with: .color(.primary.opacity(0.18 + k * 0.34)), lineWidth: 0.65)
                }
            }
        }.frame(height: 50).allowsHitTesting(false).accessibilityHidden(true)
    }
}

struct MenuHeader: View {
    @ObservedObject var manager: CaffeinateManager

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(manager.remaining ?? "Awake.")
                .font(.system(size: 34, weight: .heavy)).tracking(-1.5).monospacedDigit()
                .padding(.leading, 14)
            Wave(running: manager.active && !manager.paused)
                .frame(height: 32).padding(.top, -6)
            if manager.active || !manager.note.isEmpty {
                Text(manager.note.isEmpty ? manager.status : manager.note)
                    .font(.caption).lineLimit(2).truncationMode(.middle)
                    .padding(.horizontal, 14).padding(.top, 4)
            }
        }.frame(width: 248, height: manager.active || !manager.note.isEmpty ? 104 : 72)
    }
}
