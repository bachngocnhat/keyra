import KeyraCore
import SwiftUI

/// The cat on top of the keyboard: it walks over to the key just played, strolls about when things
/// are quiet, and dozes off when nobody plays. A click pets it.
struct StrollingCat: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Where it stands, from 0 at the left end of the keys to 1 at the right.
    @State private var spot = 0.18
    @State private var facing = 1.0
    @State private var walkingUntil = Date.distantPast
    @State private var wander: Task<Void, Never>?

    static let size = 54.0
    /// How far the cat sits down into the top edge of the keyboard case.
    static let overlap = 12.0
    /// Points a second.
    static let pace = 150.0

    var body: some View {
        GeometryReader { geometry in
            TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { timeline in
                let isWalking = timeline.date < walkingUntil
                let time = timeline.date.timeIntervalSinceReferenceDate
                MascotView(mood: isWalking ? .calm : model.catMood(), walk: isWalking ? time * 10 : nil)
                    .frame(width: Self.size, height: Self.size)
                    .rotationEffect(.degrees(isWalking ? facing * 5 : 0))
                    .contentShape(Circle())
                    .onTapGesture { model.petCat() }
                    .help(L("Mèo Keyra. Bấm để vuốt ve."))
                    .position(x: Self.size / 2 + spot * max(geometry.size.width - Self.size, 0), y: Self.size / 2)
            }
            .onChange(of: model.catSpot) { _, note in
                guard let note else { return }
                walk(to: place(of: note), width: geometry.size.width)
            }
            .onAppear { startWandering(width: { geometry.size.width }) }
            .onDisappear { wander?.cancel() }
        }
        .frame(height: Self.size)
        .accessibilityHidden(true)
    }

    /// Where a key sits along the keyboard, 0 to 1, for the cat to stand above it.
    private func place(of note: Int) -> Double {
        let range = model.keyRange
        let layout = PianoLayout(range: range)
        let clamped = min(max(note, range.lowerBound), range.upperBound)
        guard let key = layout.keys.first(where: { $0.note == clamped }), layout.whiteCount > 0 else { return spot }
        return min(max((key.x + key.width / 2) / Double(layout.whiteCount), 0), 1)
    }

    private func walk(to target: Double, width: Double) {
        let distance = abs(target - spot) * max(width - Self.size, 1)
        guard distance > 6 else { return }
        facing = target > spot ? 1 : -1
        if reduceMotion {
            spot = target
            return
        }
        let duration = max(distance / Self.pace, 0.25)
        walkingUntil = Date.now.addingTimeInterval(duration)
        withAnimation(.linear(duration: duration)) { spot = target }
    }

    /// Now and then, when nobody has played for a little while, a stroll to somewhere else.
    private func startWandering(width: @escaping () -> Double) {
        wander?.cancel()
        guard Snapshots.folder == nil else { return }
        wander = Task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(Double.random(in: 9...16)))
                guard !Task.isCancelled else { return }
                let quiet = AppModel.now - model.cat.lastActivity
                // Not while it is reacting, listening or asleep.
                guard quiet > 6, model.catMood() == .calm || model.catMood() == .thinking else { continue }
                walk(to: Double.random(in: 0.05...0.95), width: width())
            }
        }
    }
}
