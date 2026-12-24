import XCTest
@testable import KeyraCore

final class MetronomeTests: XCTestCase {
    private struct Fixed: RandomNumberGenerator {
        var values: [UInt64]
        var index = 0
        mutating func next() -> UInt64 {
            defer { index += 1 }
            return values[index % values.count]
        }
    }

    func testSubdivisionsSplitTheBeat() {
        var plan = MetronomePlan()
        plan.bpm = 60
        plan.beatsPerBar = 3
        plan.subdivision = 3
        let ticks = plan.ticks(bars: 1, muted: [])
        XCTAssertEqual(ticks.count, 9)
        XCTAssertEqual(ticks[1].time, 1.0 / 3, accuracy: 0.0001)
        XCTAssertEqual(ticks[3].time, 1, accuracy: 0.0001)
        XCTAssertTrue(ticks[0].isDownbeat)
        XCTAssertTrue(ticks[3].isBeat)
        XCTAssertFalse(ticks[4].isBeat)
    }

    func testTempoClimbsToTheTarget() {
        var plan = MetronomePlan()
        plan.bpm = 80
        plan.speedsUp = true
        plan.step = 5
        plan.everyBars = 2
        plan.targetBPM = 90
        XCTAssertEqual((0..<8).map { plan.bpm(inBar: $0) }, [80, 80, 85, 85, 90, 90, 90, 90])
        let ticks = plan.ticks(bars: 3, muted: [])
        // Bar 2 is at 85: its beats come closer together.
        XCTAssertEqual(ticks[9].time - ticks[8].time, 60.0 / 85, accuracy: 0.0001)
        plan.speedsUp = false
        XCTAssertEqual(plan.bpm(inBar: 7), 80)
    }

    func testSilentBarsNeverStartOrComeTwiceInARow() {
        var plan = MetronomePlan()
        plan.mutesBars = true
        plan.muteShare = 0.99
        var random = Fixed(values: [0])
        let muted = plan.mutedBars(count: 10, random: &random)
        XCTAssertFalse(muted.contains(0))
        XCTAssertFalse(muted.contains(1))
        XCTAssertEqual(muted, [2, 4, 6, 8])
        let ticks = plan.ticks(bars: 3, muted: muted)
        XCTAssertTrue(ticks.filter { $0.bar == 2 }.allSatisfy(\.isMuted))
        XCTAssertFalse(ticks.filter { $0.bar == 1 }.contains(where: \.isMuted))
        plan.mutesBars = false
        XCTAssertTrue(plan.mutedBars(count: 10, random: &random).isEmpty)
    }
}
