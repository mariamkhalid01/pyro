import SwiftUI

struct CleaningCard: View {
    let lock: KeyboardLock
    static let size = CGSize(width: 340, height: 330)

    var body: some View {
        VStack(spacing: 16) {
            TimelineView(.periodic(from: .now, by: 0.25)) { context in
                let left = max(0, lock.deadline?.timeIntervalSince(context.date) ?? 0)
                ZStack {
                    Circle().stroke(.white.opacity(0.08), lineWidth: 7)
                    Circle().trim(from: 0, to: left / lock.duration).stroke(Design.gold, style: StrokeStyle(lineWidth: 7, lineCap: .round)).rotationEffect(.degrees(-90))
                    VStack(spacing: 2) {
                        Text(FocusController.clock(left)).font(.system(size: 28, weight: .medium)).monospacedDigit()
                        Image(systemName: "keyboard").font(.system(size: 15)).foregroundStyle(Design.gold)
                            .symbolEffect(.bounce, value: lock.blocked)
                    }
                }
            }
            .frame(width: 118, height: 118)
            VStack(spacing: 4) {
                Text("Keyboard locked").font(.system(size: 18, weight: .semibold))
                Text(lock.blocked == 0 ? "Wipe away. Key presses do nothing." : "\(lock.blocked.counted("key press", "key presses")) ignored")
                    .font(.system(size: 12)).foregroundStyle(.white.opacity(0.65)).monospacedDigit()
            }
            Button { lock.stop() } label: { Text("Unlock keyboard").frame(maxWidth: .infinity) }.buttonStyle(.ember)
            ZStack {
                Text("Or hold Esc for 3 seconds").font(.system(size: 11)).foregroundStyle(.white.opacity(0.65)).opacity(lock.escapeProgress > 0 ? 0 : 1)
                ProgressView(value: lock.escapeProgress).tint(Design.gold).opacity(lock.escapeProgress > 0 ? 1 : 0)
            }
        }
        .padding(24)
        .frame(width: Self.size.width, height: Self.size.height)
        .foregroundStyle(Color(nsColor: PyroTheme.cream))
        .background(Color(nsColor: PyroTheme.surface), in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(.white.opacity(0.1)))
    }
}
