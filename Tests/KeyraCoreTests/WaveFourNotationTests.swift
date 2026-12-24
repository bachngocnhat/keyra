import XCTest
@testable import KeyraCore

final class WaveFourNotationTests: XCTestCase {
    func testTripletsFitTheBar() throws {
        let score = try Score(id: "t", title: "", upper: "3[ c4e d4e e4e ] f4q g4h | c5w")
        XCTAssertEqual(score.bars, 2)
        XCTAssertEqual(score.notes[0].tuplet, 3)
        XCTAssertEqual(score.notes[1].start, 1.0 / 3, accuracy: 0.001)
        XCTAssertEqual(score.notes[3].start, 1, accuracy: 0.001)
        XCTAssertEqual(score.notes[0].baseLength, 0.5)
        XCTAssertEqual(score.tuplets.count, 1)
        XCTAssertEqual(score.tuplets[0].from, 0, accuracy: 0.001)
        XCTAssertEqual(score.tuplets[0].to, 1, accuracy: 0.001)
        XCTAssertThrowsError(try Score(id: "t", title: "", upper: "3[ c4e d4e e4e f4q g4h"))
    }

    func testTwelveEightWithTriplets() throws {
        let score = try Score(id: "t", title: "", beats: 6, meter: (12, 8), upper: "c4+e4q. d4q. e4q. f4q. | g4h.~ g4h.")
        XCTAssertEqual(score.bars, 2)
    }

    func testGraceNotesTakeNoTime() throws {
        let score = try Score(id: "t", title: "", upper: "c5q {e5} d5q e5h | {e5,f5} g5w")
        XCTAssertEqual(score.notes.map(\.start), [0, 1, 2, 4])
        XCTAssertEqual(score.graces.map(\.pitch), [76, 76, 77])
        XCTAssertEqual(score.graces.map(\.order), [0, 0, 1])
        let sound = score.recorded(bpm: 60)
        XCTAssertEqual(sound.count, 7)
        // The grace sounds just before its note.
        let grace = sound.first { $0.note == 76 && $0.start < 1.5 }!
        let main = sound.first { $0.note == 74 }!
        XCTAssertLessThan(grace.start, main.start)
    }

    func testOrnamentsAddSoundsButGradeOnlyTheMainNote() throws {
        let score = try Score(id: "t", title: "", upper: "e4q@m d4q c4h@tr | c4w")
        XCTAssertEqual(score.notes[0].ornament, .mordent)
        XCTAssertEqual(score.notes[2].ornament, .trill)
        let sound = score.recorded(bpm: 60)
        XCTAssertTrue(sound.contains { $0.note == 65 }, "the mordent on E goes up to F")
        XCTAssertGreaterThan(sound.filter { $0.note == 62 }.count, 2, "the trill on C alternates with D")
        var practice = ScorePractice(score: score, hand: .right, mode: .wait)
        XCTAssertEqual(practice.targets.count, 4)
        XCTAssertTrue(practice.press(64))
        XCTAssertTrue(practice.press(65))
        XCTAssertTrue(practice.press(64))
        XCTAssertEqual(practice.wrong, 0)
        XCTAssertFalse(practice.press(70))
        XCTAssertEqual(practice.wrong, 1)

        var timed = ScorePractice(score: score, hand: .right, mode: .timed)
        XCTAssertEqual(timed.press(60, atBeat: 2), .perfect)
        XCTAssertEqual(timed.press(62, atBeat: 2.3), .played)
        XCTAssertEqual(timed.press(60, atBeat: 2.6), .played)
        XCTAssertEqual(timed.wrong, 0)
    }

    func testGraceKeysAreNotMistakes() throws {
        let score = try Score(id: "t", title: "", upper: "{d5} c5q d5q e5h")
        var practice = ScorePractice(score: score, hand: .right, mode: .wait)
        XCTAssertTrue(practice.press(74))
        XCTAssertTrue(practice.press(72))
        XCTAssertEqual(practice.wrong, 0)
    }

    func testTwoVoicesInOneHand() throws {
        let score = try Score(id: "t", title: "", upper: "e5q f5q g5h | c5w", upper2: "c4h b3h | c4w")
        XCTAssertEqual(Set(score.notes.map(\.voice)), [1, 2])
        XCTAssertEqual(score.notes.filter { $0.voice == 2 }.map(\.pitch), [60, 59, 60])
        XCTAssertThrowsError(try Score(id: "t", title: "", upper: "e5w", upper2: "c4h"))
        let practice = ScorePractice(score: score, hand: .right, mode: .wait)
        XCTAssertEqual(practice.current.map(\.pitch).sorted(), [60, 76])
    }

    func testNineEightAndThreeEight() throws {
        let nine = try Score(id: "n", title: "", meter: (9, 8), upper: "c4q. d4q. e4q. | f4e g4e a4e b4q. c5q. | c5q.~ c5q.~ c5q.")
        XCTAssertEqual(nine.beatsPerBar, 4.5)
        XCTAssertEqual(nine.bars, 3)
        XCTAssertTrue(nine.isCompound)
        XCTAssertEqual(nine.pulsesPerBar, 3)
        XCTAssertTrue(nine.isDownbeat(4.5))
        let three = try Score(id: "t", title: "", meter: (3, 8), upper: "c4e d4e e4e | f4q.")
        XCTAssertEqual(three.beatsPerBar, 1.5)
        XCTAssertEqual(three.bars, 2)
        XCTAssertThrowsError(try Score(id: "f", title: "", meter: (5, 16), upper: "c4s c4s c4s c4s c4s"))
        let song = FallingSong(score: nine, title: "n")
        XCTAssertEqual(song.barStart(2), 9)
    }

    func testCrossingNotesAreDrawnOnTheOtherStaff() throws {
        let score = try Score(id: "x", title: "", upper: "c4+e4w", lower: "c3q g3q g4h@x")
        let crossing = try XCTUnwrap(score.notes.first { $0.pitch == 67 })
        XCTAssertEqual(crossing.staff, .lower)
        XCTAssertEqual(crossing.drawnStaff, .upper)
        XCTAssertEqual(score.position(of: crossing), 2)
        XCTAssertTrue(score.includes(crossing, hand: .left))
        XCTAssertEqual(score.spacing, 1)
        XCTAssertGreaterThan(try Score(id: "s", title: "", upper: "c4s d4s e4s f4s g4h.").spacing, 1)
    }
}
