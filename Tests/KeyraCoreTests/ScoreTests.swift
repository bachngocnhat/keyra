import XCTest
@testable import KeyraCore

final class ScoreTests: XCTestCase {
    func testReadsLengthsFingersTiesAndMarks() throws {
        let score = try Score(id: "t", title: "", upper: "p (c4q'1 d4e!'2 e4e) f#4h~ | f#4q bb3h. | c4+e4+g4w'135")
        let notes = score.notes
        XCTAssertEqual(notes.map(\.pitch), [60, 62, 64, 66, 66, 58, 60, 64, 67])
        XCTAssertEqual(notes.map(\.start), [0, 1, 1.5, 2, 4, 5, 8, 8, 8])
        XCTAssertEqual(notes[0].finger, 1)
        XCTAssertTrue(notes[1].isStaccato)
        XCTAssertTrue(notes[3].tiedToNext)
        XCTAssertTrue(notes[4].isTiedFromPrevious)
        XCTAssertEqual(notes[5].length, 3)
        XCTAssertEqual(notes[5].baseLength, 2)
        XCTAssertEqual(notes[6...].map(\.finger), [1, 3, 5])
        XCTAssertEqual(score.marks, [Score.Mark(start: 0, staff: .upper, text: "p")])
        XCTAssertEqual(score.slurs, [Score.Slur(staff: .upper, from: 0, to: 1.5)])
        XCTAssertEqual(score.bars, 3)
        // The tie makes one long sound.
        let sound = score.recorded(bpm: 60)
        XCTAssertEqual(sound.filter { $0.note == 66 }.count, 1)
        XCTAssertEqual(sound.first { $0.note == 66 }!.duration, 3 * 0.95, accuracy: 0.001)
    }

    func testRejectsWrongBarsAndTokens() {
        XCTAssertThrowsError(try Score(id: "t", title: "", upper: "c4q c4q | c4w")) { error in
            XCTAssertEqual(error as? Score.ParseError, .barLength(staff: .upper, bar: 1, beats: 2))
        }
        XCTAssertThrowsError(try Score(id: "t", title: "", upper: "x4q")) { error in
            XCTAssertEqual(error as? Score.ParseError, .badToken("x4q"))
        }
        XCTAssertThrowsError(try Score(id: "t", title: "", upper: "c4w", lower: "c3w | c3w"))
    }

    func testLyricsFollowUpperNotes() throws {
        let score = try Score(id: "t", title: "", upper: "c4h~ c4h | rq d4q e4h", lyrics: "la _ mi")
        XCTAssertEqual(score.lyrics, [0: "la", 6: "mi"])
    }

    func testEveryCoursePieceReads() throws {
        let scores = try Course.makeScores() + Course.makeSecondScores() + Course.makeThirdScores() + Course.makeFourthScores()
            + Course.makeFifthScores() + Course.makeSixthScores()
        XCTAssertEqual(Set(scores.map(\.id)).count, scores.count)
        let lessons = Course.lessons
        XCTAssertEqual(lessons.count, 90)
        XCTAssertEqual(lessons.map(\.number), Array(1...90))
        XCTAssertEqual(Set(lessons.map(\.id)).count, 90)
        for lesson in lessons {
            XCTAssertFalse(lesson.pieces.isEmpty)
            for piece in lesson.pieces {
                XCTAssertGreaterThan(piece.bars, 1, piece.id)
                // Fingers stay 1 to 5, and the right hand plays the upper staff.
                XCTAssertTrue(piece.notes.allSatisfy { ($0.finger ?? 1) >= 1 && ($0.finger ?? 1) <= 5 }, piece.id)
                // Every note fits on its staff with at most four ledger lines.
                XCTAssertTrue(piece.notes.allSatisfy { note in piece.position(of: note).map { (-8)...16 ~= $0 } ?? true }, piece.id)
                if !piece.lyrics.isEmpty {
                    let onsets = Set(piece.notes.filter { $0.staff == .upper && !$0.isRest && !$0.isTiedFromPrevious }.map(\.start))
                    XCTAssertEqual(piece.lyrics.count, onsets.count, "\(piece.id) has a syllable for every note")
                }
            }
        }
    }

    func testWaitModeNeedsEveryNoteOfABeat() throws {
        let score = try Score(id: "t", title: "", upper: "e4h c4h", lower: "c3w")
        var practice = ScorePractice(score: score, hand: .both, mode: .wait)
        XCTAssertEqual(Set(practice.current.map(\.pitch)), [64, 48])
        XCTAssertFalse(practice.press(60))
        XCTAssertTrue(practice.press(48))
        XCTAssertEqual(practice.current.map(\.pitch), [64])
        XCTAssertTrue(practice.press(64))
        XCTAssertTrue(practice.press(60))
        XCTAssertTrue(practice.isFinished)
        XCTAssertEqual(practice.wrong, 1)
        XCTAssertEqual(practice.stars(tempo: 1), 1)
        // One hand only.
        XCTAssertEqual(ScorePractice(score: score, hand: .left, mode: .wait).targets.map(\.pitch), [48])
    }

    func testTimedModeGradesAndStars() throws {
        let score = try Score(id: "t", title: "", upper: "c4q d4q e4q f4q | g4w")
        var practice = ScorePractice(score: score, hand: .both, mode: .timed)
        XCTAssertEqual(practice.press(60, atBeat: 0.05), .perfect)
        XCTAssertEqual(practice.press(62, atBeat: 1.2), .good)
        XCTAssertNil(practice.press(70, atBeat: 2))
        practice.expire(atBeat: 2.35)
        XCTAssertNil(practice.grades[2])
        practice.expire(atBeat: 2.45)
        XCTAssertEqual(practice.grades[2], .missed)
        XCTAssertEqual(practice.press(65, atBeat: 3), .perfect)
        XCTAssertEqual(practice.press(67, atBeat: 4), .perfect)
        XCTAssertTrue(practice.isFinished)
        XCTAssertEqual(practice.accuracy, 0.8, accuracy: 0.001)
        XCTAssertEqual(practice.stars(tempo: 1), 2)

        var clean = ScorePractice(score: score, hand: .both, mode: .timed)
        for (index, pitch) in [60, 62, 64, 65, 67].enumerated() { clean.press(pitch, atBeat: Double(index)) }
        XCTAssertEqual(clean.stars(tempo: 1), 3)
        XCTAssertEqual(clean.stars(tempo: 0.8), 2)
        XCTAssertEqual(clean.stars(tempo: 0.5), 1)
    }

    func testLessonsOpenInOrder() {
        let lessons = Course.lessons
        XCTAssertTrue(Course.isOpen(0, lessons: lessons, stars: [:]))
        XCTAssertFalse(Course.isOpen(1, lessons: lessons, stars: ["course-1a": 3]))
        XCTAssertTrue(Course.isOpen(1, lessons: lessons, stars: ["course-1a": 3, "course-1b": 1]))
    }

    func testAccompanimentIsTheOtherHandAndTheTeacher() throws {
        let score = try Score(id: "t", title: "", beats: 2, bpm: 60, upper: "c5q d5q", lower: "c3h", teacher: "e4h")
        XCTAssertEqual(Set(score.accompaniment(bpm: 60, for: .right).map(\.note)), [48, 64])
        XCTAssertEqual(Set(score.accompaniment(bpm: 60, for: .left).map(\.note)), [72, 74, 64])
        XCTAssertEqual(score.accompaniment(bpm: 60, for: .both).map(\.note), [64])
        XCTAssertEqual(score.accompaniment(bpm: 60, for: .both).first?.velocity, 58)
    }
}

final class ScoreNotationTests: XCTestCase {
    func testCompoundMeterCountsDottedQuarters() throws {
        let score = try Score(id: "six", title: "", meter: (6, 8), pickup: 0.5,
                              upper: "c4e | e4q g4e c5q. | g4q. e4q")
        XCTAssertEqual(score.beatsPerBar, 3)
        XCTAssertTrue(score.isCompound)
        XCTAssertEqual(score.pulsesPerBar, 2)
        XCTAssertEqual(score.barLines, [0, 0.5, 3.5, 6])
        // The upbeat is the last eighth of its bar: clicks fall on 0.5 and 2, not on 0.
        XCTAssertFalse(score.isPulse(0))
        XCTAssertTrue(score.isPulse(0.5))
        XCTAssertTrue(score.isPulse(2))
        XCTAssertFalse(score.isPulse(1.5))
        XCTAssertTrue(score.isDownbeat(0.5))
        XCTAssertTrue(score.isDownbeat(-2.5))
        XCTAssertThrowsError(try Score(id: "seven", title: "", meter: (7, 16), upper: "c4q. d4q"))
    }

    func testPedalSustainsAndAccentsAreLouder() throws {
        let score = try Score(id: "ped", title: "", bpm: 60, upper: "c4q^ e4q g4h | c5w",
                              lower: "ped c3h g3h * ped | c3w")
        XCTAssertEqual(score.pedals, [Score.Pedal(from: 0, to: 4), Score.Pedal(from: 4, to: 8)])
        let sounds = score.recorded(bpm: 60)
        let low = try XCTUnwrap(sounds.first { $0.note == 48 })
        XCTAssertEqual(low.duration, 4 * 0.98, accuracy: 0.01)
        let accented = try XCTUnwrap(sounds.first { $0.note == 60 })
        let plain = try XCTUnwrap(sounds.first { $0.note == 64 })
        XCTAssertGreaterThan(accented.velocity, plain.velocity)
        XCTAssertTrue(score.notes.first { $0.pitch == 60 }?.isAccented == true)
    }

    func testKeySignatureHidesItsOwnAccidentals() throws {
        // G major: F sharp is in the key; an F natural later in the bar needs a natural sign.
        let score = try Score(id: "g", title: "", key: 1, upper: "g4q f#4q f4q f4q | f#4w")
        XCTAssertEqual(score.accidentals(), [2: 0])
        XCTAssertEqual(Score.keyAlter(letter: 3, key: 1), 1)
        XCTAssertEqual(Score.keyAlter(letter: 6, key: -1), -1)
    }

    func testFlatsAreSpelledAsFlats() throws {
        let score = try Score(id: "f", title: "", key: -1, upper: "bb4q a#4q bb4h")
        XCTAssertEqual(score.notes[0].pitch, score.notes[1].pitch)
        XCTAssertEqual(score.notes[0].alter, -1)
        XCTAssertEqual(score.notes[1].alter, 1)
        XCTAssertNotEqual(score.notes[0].step, score.notes[1].step)
        XCTAssertEqual(score.accidentals(), [1: 1])
    }

    func testPickupBars() throws {
        let score = try Score(id: "u", title: "", beats: 3, pickup: 1, upper: "c4q | e4h. | g4h")
        XCTAssertEqual(score.barLines, [0, 1, 4, 6])
        XCTAssertEqual(score.bars, 3)
        XCTAssertTrue(score.hasPickup)
        XCTAssertEqual(score.bar(at: 0.5), 0)
        XCTAssertEqual(score.bar(at: 4), 2)
        XCTAssertThrowsError(try Score(id: "u", title: "", beats: 3, pickup: 1, upper: "c4h | e4h."))
    }

    func testDynamicsAndWedgesSetLoudness() throws {
        let score = try Score(id: "d", title: "", upper: "p < c4q d4q e4q f4q | f g4w")
        XCTAssertEqual(score.hairpins.count, 1)
        XCTAssertEqual(score.hairpins.first?.isCrescendo, true)
        let loudness = score.velocities()
        XCTAssertEqual(loudness[0], 52)
        XCTAssertGreaterThan(loudness[3]!, loudness[1]!)
        XCTAssertEqual(loudness[4], 96)
        XCTAssertEqual(score.recorded(bpm: 60).first?.velocity, 52)
    }

    func testSixteenths() throws {
        let score = try Score(id: "s", title: "", beats: 2, upper: "c4s d4s e4s f4s g4q")
        XCTAssertEqual(score.notes.map(\.start), [0, 0.25, 0.5, 0.75, 1])
    }
}
