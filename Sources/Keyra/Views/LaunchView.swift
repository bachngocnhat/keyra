import KeyraCore
import SwiftUI

/// The first second of the app: the cat jumps in, waves, and the window fades into the app.
/// A click skips it; with Reduce Motion it only fades.
struct LaunchView: View {
    let done: () -> Void
    /// Drawn as the last frame, for snapshots.
    var isStill = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isIn = false
    @State private var waves = false

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0x8F5CFF), Color(hex: 0x5B3FD6), Color(hex: 0x2F6FDF)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            RadialGradient(colors: [.white.opacity(0.25), .clear], center: .center, startRadius: 0, endRadius: 320)
            VStack(spacing: 18) {
                MascotView(mood: waves ? .happy : .calm)
                    .frame(width: 230, height: 230)
                    .scaleEffect(isIn ? 1 : 0.3)
                    .rotationEffect(.degrees(isIn ? 0 : -18))
                    .offset(y: isIn ? 0 : 160)
                Text("Keyra").font(.system(size: 56, weight: .heavy, design: .rounded)).foregroundStyle(.white)
                    .opacity(isIn ? 1 : 0)
                Text(L("Học piano cùng chú mèo tinh nghịch")).font(.title3.weight(.semibold)).foregroundStyle(.white.opacity(0.85))
                    .opacity(isIn ? 1 : 0)
            }
        }
        .ignoresSafeArea()
        .contentShape(Rectangle())
        .onTapGesture(perform: done)
        .onAppear {
            if isStill {
                isIn = true
                waves = true
                return
            }
            withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .spring(response: 0.55, dampingFraction: 0.6)) { isIn = true }
            Task {
                try? await Task.sleep(for: .milliseconds(650))
                waves = true
                try? await Task.sleep(for: .milliseconds(900))
                done()
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Keyra")
    }
}
