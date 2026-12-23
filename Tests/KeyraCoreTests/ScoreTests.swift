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
        let scores = try Course.makeScores()
        XCTAssertEqual(Set(scores.map(\.id)).count, scores.count)
        let lessons = Course.lessons
        XCTAssertEqual(lessons.count, 10)
        for lesson in lessons {
            XCTAssertFalse(lesson.pieces.isEmpty)
            for piece in lesson.pieces {
                XCTAssertGreaterThan(piece.bars, 1, piece.id)
                // Fingers stay 1 to 5, and the right hand plays the upper staff.
                XCTAssertTrue(piece.notes.allSatisfy { ($0.finger ?? 1) >= 1 && ($0.finger ?? 1) <= 5 }, piece.id)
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
