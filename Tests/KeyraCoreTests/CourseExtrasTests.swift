import Foundation
import XCTest
@testable import KeyraCore

final class SightReadingTests: XCTestCase {
    func testEveryLessonMakesAPlayablePiece() {
        for lesson in 1...90 {
            for seed in 0..<25 as Range<UInt64> {
                let score = SightReading.make(lesson: lesson, seed: seed)
                XCTAssertEqual(score.bars, 4, "\(lesson)/\(seed)")
                XCTAssertTrue(score.id.hasPrefix(SightReading.prefix))
                XCTAssertTrue(score.notes.allSatisfy { score.position(of: $0).map { (-4)...12 ~= $0 } ?? true }, "\(lesson)/\(seed)")
                // Only positions taught by then.
                let opened = SightReading.positions.filter { $0.lesson <= lesson }.map(\.key)
                XCTAssertTrue(opened.contains(score.key), "\(lesson)/\(seed)")
                XCTAssertEqual(score.hasLower, lesson >= 8, "\(lesson)/\(seed)")
                if lesson < 7 { XCTAssertEqual(score.beatsPerBar, 4) }
                if lesson < 10 { XCTAssertTrue(score.notes.allSatisfy { $0.length >= 1 }, "\(lesson)/\(seed)") }
                if lesson < 31 { XCTAssertFalse(score.isCompound) }
                if lesson < 41 { XCTAssertTrue(score.tuplets.isEmpty) }
            }
        }
    }

    func testLaterLessonsBringTripletsAndNewKeys() {
        let scores = (0..<80 as Range<UInt64>).map { SightReading.make(lesson: 60, seed: $0) }
        XCTAssertTrue(scores.contains { !$0.tuplets.isEmpty })
        XCTAssertTrue(scores.contains { $0.key == -3 })
        XCTAssertTrue(scores.contains { $0.key == 4 })
        XCTAssertFalse(scores.contains { $0.beatsPerBar == 4.5 })
        let later = (0..<80 as Range<UInt64>).map { SightReading.make(lesson: 70, seed: $0) }
        XCTAssertTrue(later.contains { $0.beatsPerBar == 4.5 }, "9/8 from lesson 63")
        XCTAssertTrue(later.contains { $0.beatsPerBar == 1.5 }, "3/8 from lesson 64")
    }

    func testEarlyLessonsUseOnlyCDE() {
        for seed in 0..<40 as Range<UInt64> {
            XCTAssertTrue(Set(SightReading.make(lesson: 2, seed: seed).pitches).isSubset(of: [60, 62, 64]))
        }
    }

    func testSameSeedSamePiece() {
        XCTAssertEqual(SightReading.make(lesson: 20, seed: 7), SightReading.make(lesson: 20, seed: 7))
        let pieces = Set((0..<10 as Range<UInt64>).map { SightReading.make(lesson: 20, seed: $0).notes.compactMap(\.pitch) })
        XCTAssertGreaterThan(pieces.count, 5)
    }
}

final class TakeRecorderTests: XCTestCase {
    func testPedalHoldsReleasedKeys() {
        var take = TakeRecorder(start: 10)
        take.handle(.on(note: 60, velocity: 80), at: 10.5)
        take.handle(.pedal(down: true), at: 10.6)
        take.handle(.off(note: 60), at: 11)
        take.handle(.on(note: 64, velocity: 70), at: 11.5)
        take.handle(.pedal(down: false), at: 12)
        let notes = take.finished(at: 13)
        XCTAssertEqual(notes.count, 2)
        XCTAssertEqual(notes[0].start, 0.5, accuracy: 0.001)
        XCTAssertEqual(notes[0].duration, 1.5, accuracy: 0.001)
        // Still held at the end.
        XCTAssertEqual(notes[1].duration, 1.5, accuracy: 0.001)
        XCTAssertEqual(notes[1].velocity, 70)
    }

    func testReplayedKeyEndsTheOldNote() {
        var take = TakeRecorder(start: 0)
        take.handle(.pedal(down: true), at: 0)
        take.handle(.on(note: 60, velocity: 80), at: 1)
        take.handle(.off(note: 60), at: 1.2)
        take.handle(.on(note: 60, velocity: 80), at: 2)
        let notes = take.finished(at: 3)
        XCTAssertEqual(notes.map(\.duration), [1, 1])
    }
}

final class CourseReviewTests: XCTestCase {
    private let piece = try! Score(id: "course-1a", title: "", upper: "c4q d4q e4q f4q | g4q f4q e4q d4q | c4w")

    private func log(slipping bar: Int?, at date: Date) -> PieceLog {
        var log = PieceLog()
        for _ in 0..<2 {
            var practice = ScorePractice(score: piece, hand: .both, mode: .timed)
            for target in practice.targets {
                if piece.bar(at: target.start) == bar { practice.press(target.pitch + 1, atBeat: target.start) }
                practice.press(target.pitch, atBeat: target.start)
            }
            practice.expire(atBeat: piece.length + 1)
            log.record(practice, score: piece, tempo: 1, hand: .both, isSection: false, stars: 2, on: date)
        }
        return log
    }

    func testTroubleThenOldPiecesThenNextLesson() {
        let lessons = Course.lessons
        let now = Date()
        let first = lessons[0].pieces.map(\.id), second = lessons[1].pieces.map(\.id)
        let stars = [first[0]: 2, first[1]: 3, second[0]: 1]
        let journal = [first[0]: log(slipping: 1, at: now.addingTimeInterval(-3600)),
                       first[1]: log(slipping: nil, at: now.addingTimeInterval(-10 * 86400))]
        let items = CourseReview.today(lessons: lessons, stars: stars, journal: journal, now: now)
        XCTAssertEqual(items, [.troubleBar(pieceID: first[0], bar: 1), .revisit(pieceID: first[1], days: 10),
                               .nextLesson(lessonID: lessons[1].id)])
        XCTAssertFalse(CourseReview.isFinished(lessons: lessons, stars: stars))
        let all = Dictionary(uniqueKeysWithValues: lessons.flatMap(\.pieces).map { ($0.id, 1) })
        XCTAssertTrue(CourseReview.isFinished(lessons: lessons, stars: all))
        XCTAssertEqual(CourseReview.today(lessons: lessons, stars: all, journal: [:], now: now), [.polish(pieceID: first[0], stars: 1), .polish(pieceID: first[1], stars: 1)])
    }
}

final class CatMindTests: XCTestCase {
    func testReactsToNotesThenSettles() {
        var cat = CatMind(now: 0)
        XCTAssertEqual(cat.mood(at: 1, isListening: false), .calm)
        cat.heard(correct: true, at: 2)
        XCTAssertEqual(cat.mood(at: 2.1, isListening: false), .happy)
        XCTAssertEqual(cat.mood(at: 3, isListening: false), .calm)
        cat.heard(correct: false, at: 4)
        XCTAssertEqual(cat.mood(at: 4.1, isListening: false), .surprised)
        cat.heard(correct: false, at: 5)
        cat.heard(correct: false, at: 6)
        XCTAssertEqual(cat.mood(at: 6.1, isListening: false), .sad)
        XCTAssertEqual(cat.mood(at: 9, isListening: true), .listening)
    }

    func testStreaksExciteAndQuietSendsToSleep() {
        var cat = CatMind(now: 0)
        for index in 1...CatMind.cheerEvery { cat.heard(correct: true, at: Double(index)) }
        XCTAssertEqual(cat.mood(at: Double(CatMind.cheerEvery) + 0.1, isListening: false), .excited)
        let last = Double(CatMind.cheerEvery)
        XCTAssertEqual(cat.mood(at: last + CatMind.wonderAfter + 1, isListening: false), .thinking)
        XCTAssertEqual(cat.mood(at: last + CatMind.sleepAfter + 1, isListening: false), .sleepy)
        cat.finished(stars: 3, at: 200)
        XCTAssertEqual(cat.mood(at: 201, isListening: false), .proud)
        cat.petted(at: 300)
        XCTAssertEqual(cat.mood(at: 300.5, isListening: false), .wink)
    }
}
