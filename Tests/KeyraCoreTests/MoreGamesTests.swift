import XCTest
@testable import KeyraCore

final class MoreGamesTests: XCTestCase {
    func testFireflyCatchScoresSpeedAndEscapes() {
        var game = FireflyGame(start: 0)
        game.update(at: 0.5, range: 60...72) { _ in 64 }
        XCTAssertNil(game.current)
        game.update(at: 1, range: 60...72) { _ in 64 }
        XCTAssertEqual(game.current?.note, 64)
        XCTAssertEqual(game.press(65, at: 1.1), false)
        XCTAssertEqual(game.press(64, at: 1), true)
        XCTAssertEqual(game.score, 100)
        // The next one escapes when nobody catches it.
        game.update(at: 2, range: 60...72) { _ in 64 }
        XCTAssertNotEqual(game.current?.note, 64, "never the same key twice in a row")
        game.update(at: 10, range: 60...72)
        XCTAssertEqual(game.escaped, 1)
        XCTAssertEqual(game.combo, 0)
    }

    func testFireflyEndsAfterTotal() {
        var game = FireflyGame(start: 0)
        var time = 1.0
        while !game.isOver {
            game.update(at: time, range: 48...72)
            if let note = game.current?.note { game.press(note, at: time) }
            time += 0.5
        }
        XCTAssertEqual(game.caught, FireflyGame.total)
    }

    func testFrogJumpsOnlyOnExactNote() {
        var game = FrogGame(clef: .treble, pads: [60, 64, 67, 72])
        XCTAssertFalse(game.answer(72))
        XCTAssertEqual(game.splashes, 1)
        XCTAssertTrue(game.answer(60))
        XCTAssertTrue(game.answer(64))
        XCTAssertEqual(game.crossed, 2)
        XCTAssertEqual(game.score, 21)
        XCTAssertEqual(game.pads.count, FrogGame.visible)
        XCTAssertEqual(game.pads.first, 67)
        XCTAssertTrue(game.pads.allSatisfy { Staff.notes(.treble).contains($0) })
    }

    func testIntervalClimbSlidesBackOnMistakes() {
        var climb = IntervalClimb(first: .init(start: 60, semitones: 4, isUp: true))
        XCTAssertEqual(climb.step.target, 64)
        XCTAssertEqual(climb.answer(64), .correct)
        XCTAssertEqual(climb.height, 1)
        let wrong = climb.step.target + 1
        XCTAssertEqual(climb.answer(wrong), .wrong)
        XCTAssertEqual(climb.height, 0)
        var answer = IntervalClimb.Answer.correct
        while answer != .summit { answer = climb.answer(climb.step.target) }
        XCTAssertTrue(climb.isFinished)
        XCTAssertEqual(climb.score(seconds: 30), 1000 - 240 - 60)
    }

    func testIntervalStepsStayOnTheKeyboard() {
        for height in 0..<10 {
            for start in [48, 60, 79, 84] {
                let step = IntervalClimb.makeStep(height: height, from: start)
                XCTAssertTrue((53...79).contains(step.target) || (start == step.start), "\(step)")
                XCTAssertTrue((41...91).contains(step.target))
            }
        }
    }

    func testBeatKeeperGradesNearestBeat() {
        var keeper = BeatKeeper(bpm: 60, start: 10, heard: 2, silent: 2)
        XCTAssertEqual(keeper.tap(at: 10.02), .perfect)
        XCTAssertNil(keeper.tap(at: 10.03), "same beat twice")
        XCTAssertEqual(keeper.tap(at: 10.92), .good)
        XCTAssertNil(keeper.tap(at: 11.5), "between beats")
        XCTAssertEqual(keeper.tap(at: 12.2), .off)
        XCTAssertFalse(keeper.isFinished(at: 13.4))
        XCTAssertTrue(keeper.isFinished(at: 13.6))
        keeper.finish()
        XCTAssertEqual(keeper.grades, [.perfect, .good, .off, .missed])
        XCTAssertEqual(keeper.score, 10 + 6 + 4)
        XCTAssertEqual(keeper.maxScore, 60)
    }
}
