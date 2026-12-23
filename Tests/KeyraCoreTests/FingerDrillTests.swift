@testable import KeyraCore
import XCTest

final class FingerDrillTests: XCTestCase {
    func testLevelsHoldEveryExercise() {
        let levels = Library.exerciseLevels
        XCTAssertEqual(levels.count, 6)
        let pieces = levels.flatMap(\.pieces)
        XCTAssertGreaterThanOrEqual(pieces.count, 100)
        XCTAssertEqual(Set(pieces.map(\.id)).count, pieces.count)
        // The first exercises keep their ids, so progress and milestones still count.
        for old in Library.classicExercises {
            XCTAssertTrue(pieces.contains { $0.id == old.id && $0.steps == old.steps }, old.id)
        }
        for level in levels { XCTAssertGreaterThanOrEqual(level.pieces.count, 10, level.id) }
    }

    func testEveryStepHasFingersInRange() {
        for piece in Library.exercises {
            XCTAssertGreaterThanOrEqual(piece.steps.count, 7, piece.id)
            for step in piece.steps {
                XCTAssertEqual(step.fingers.count, step.notes.count, piece.id)
                XCTAssertTrue(step.notes.allSatisfy { (36...96).contains($0) }, piece.id)
                XCTAssertTrue(step.fingers.allSatisfy { (1...5).contains($0) }, piece.id)
                XCTAssertEqual(Set(step.notes).count, step.notes.count, piece.id)
            }
        }
    }

    /// In one hand, passing to a lower finger while going up needs the thumb to pass under,
    /// and passing to a higher finger while going down needs a finger to cross over the thumb.
    func testFingeringFollowsTheHand() {
        for piece in Library.exercises where piece.steps.allSatisfy({ $0.notes.count == 1 }) {
            // Only exercises for one hand.
            guard piece.id.hasSuffix("-right") || piece.id.hasSuffix("-left") || piece.id == "thumb-under" else { continue }
            let isLeft = piece.id.hasSuffix("-left")
            for (a, b) in zip(piece.steps, piece.steps.dropFirst()) {
                let (n1, f1, n2, f2) = (a.notes[0], a.fingers[0], b.notes[0], b.fingers[0])
                if n1 == n2 { continue }
                XCTAssertNotEqual(f1, f2, "\(piece.id): same finger on \(n1) then \(n2)")
                let rising = n2 > n1
                // Seen from the thumb: towards the thumb side or away from it.
                let awayFromThumb = isLeft ? !rising : rising
                if awayFromThumb && f2 < f1 { XCTAssertEqual(f2, 1, "\(piece.id): \(n1)/\(f1) → \(n2)/\(f2)") }
                if !awayFromThumb && f2 > f1 { XCTAssertEqual(f1, 1, "\(piece.id): \(n1)/\(f1) → \(n2)/\(f2)") }
            }
        }
    }

    func testScalesAndRuns() {
        let pieces = Dictionary(uniqueKeysWithValues: Library.exercises.map { ($0.id, $0) })
        XCTAssertEqual(pieces["scale2-g-right"]!.steps.prefix(8).map { $0.notes[0] }, [67, 69, 71, 72, 74, 76, 78, 79])
        XCTAssertEqual(pieces["scale2-am-right"]!.steps[6].notes, [80])
        XCTAssertEqual(pieces["scale2-f-right"]!.steps[3].fingers, [4])
        XCTAssertEqual(pieces["scale2-c-right"]!.steps.count, 29)
        XCTAssertEqual(pieces["scale2-c-right"]!.steps.last!.notes, [60])
        // Hanon-style runs come back down to where they started.
        let run = pieces["run-2-right"]!
        XCTAssertEqual(run.steps.prefix(8).map { $0.notes[0] }, [60, 64, 69, 67, 65, 67, 65, 64])
        XCTAssertEqual(run.steps.last!.notes, [60])
        XCTAssertEqual(pieces["run-2-left"]!.steps.first!.fingers, [5])
        // Five-finger patterns are mirrored for the left hand: the same fingers, C3 under finger 5.
        XCTAssertEqual(pieces["tap-left"]!.steps.first!.notes, [55])
        XCTAssertEqual(pieces["tap-left"]!.steps[16].notes, [48])
        XCTAssertEqual(pieces["chromatic-right"]!.steps.map { $0.notes[0] }, Array(60...72) + (60...71).reversed())
    }

    func testWarmUp() {
        let levels = Library.exerciseLevels
        let fresh = FingerDrills.warmUp(levels: levels, completed: [], day: 0)
        XCTAssertEqual(fresh.map(\.id), ["five-right", "five-left", "tap-right"])
        let firstLevel = Set(levels[0].pieces.map(\.id))
        let warm = FingerDrills.warmUp(levels: levels, completed: firstLevel, day: 3)
        XCTAssertEqual(warm.count, 3)
        XCTAssertEqual(warm[0].id, levels[1].pieces[0].id)
        XCTAssertTrue(firstLevel.contains(warm[2].id))
        XCTAssertNotEqual(FingerDrills.warmUp(levels: levels, completed: firstLevel, day: 4)[2].id, warm[2].id)
    }
}
