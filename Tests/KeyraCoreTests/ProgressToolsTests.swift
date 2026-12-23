import XCTest
@testable import KeyraCore

final class RunReviewTests: XCTestCase {
    /// p for two bars, then f for two bars, one note a beat, at 60 BPM so a beat is a second.
    private let score = try! Score(id: "r", title: "", upper: "p c4q d4q e4q f4q | g4q f4q e4q d4q | f c5q b4q a4q g4q | f4q e4q d4q c4q")

    private func take(_ velocities: (Int) -> Int, offset: (Int) -> Double = { _ in 0 }) -> [RecordedNote] {
        score.notes.indices.compactMap { index in
            let note = score.notes[index]
            guard let pitch = note.pitch else { return nil }
            return RecordedNote(note: pitch, velocity: velocities(index), start: note.start + offset(index), duration: note.length * 0.9)
        }
    }

    func testMatchesNotesAndFindsExtras() {
        var played = take { _ in 70 }
        played.removeAll { $0.note == 67 }
        played.append(RecordedNote(note: 61, velocity: 60, start: 2.02, duration: 0.2))
        let review = RunReview(score: score, hand: .both, played: played, secondsPerBeat: 1)
        XCTAssertEqual(review.notes.count, 16)
        XCTAssertEqual(review.played.count, 14)
        XCTAssertEqual(review.extras.map(\.pitch), [61])
        XCTAssertEqual(review.timing, 1, accuracy: 0.001)
    }

    func testFollowingTheDynamicsScoresWell() throws {
        let good = RunReview(score: score, hand: .both, played: take { $0 < 8 ? 48 : 96 }, secondsPerBeat: 1)
        XCTAssertGreaterThan(try XCTUnwrap(good.dynamics(in: score)), 0.85)
        XCTAssertTrue(good.advice.contains(.goodDynamics))

        let flat = RunReview(score: score, hand: .both, played: take { _ in 80 }, secondsPerBeat: 1)
        XCTAssertLessThan(try XCTUnwrap(flat.dynamics(in: score)), 0.3)
        XCTAssertTrue(flat.advice.contains(.flat))

        let backwards = RunReview(score: score, hand: .both, played: take { $0 < 8 ? 90 + $0 % 3 : 60 + $0 % 3 }, secondsPerBeat: 1)
        XCTAssertTrue(backwards.advice.contains(.contrast(softBar: 0, loudBar: 2)))
    }

    func testNothingToJudgeWithoutDynamics() {
        let plain = try! Score(id: "p", title: "", upper: "c4q d4q e4q f4q | g4q f4q e4q d4q")
        let review = RunReview(score: plain, hand: .both, played: plain.recorded(bpm: 60), secondsPerBeat: 1)
        XCTAssertNil(review.dynamics(in: plain))
        XCTAssertEqual(review.advice, [.steady])
    }

    func testFindsRushingBarsAndShortHolds() {
        let review = RunReview(score: score, hand: .both, played: take({ _ in 70 }, offset: { (4..<8).contains($0) ? -0.2 : 0 }), secondsPerBeat: 1)
        XCTAssertTrue(review.advice.contains(.early(bar: 1)))
        let held = try! Score(id: "h", title: "", upper: "c4h d4h | e4h f4h")
        let short = held.recorded(bpm: 60).map { RecordedNote(note: $0.note, velocity: 70, start: $0.start, duration: 0.5) }
        XCTAssertTrue(RunReview(score: held, hand: .both, played: short, secondsPerBeat: 1).advice.contains(.shortHolds(bar: 0)))
    }

    func testCrescendoAndBalance() {
        let swell = try! Score(id: "c", title: "", upper: "p < c4q d4q e4q f4q | g4q a4q b4q c5q / f", lower: "c3w | g2w")
        let flat = swell.recorded(bpm: 60).map { RecordedNote(note: $0.note, velocity: $0.note < 60 ? 100 : 70, start: $0.start, duration: $0.duration) }
        let review = RunReview(score: swell, hand: .both, played: flat, secondsPerBeat: 1)
        XCTAssertTrue(review.advice.contains { if case .hairpin(_, _, true) = $0 { true } else { false } })
        let both = try! Score(id: "b", title: "", upper: "e4q d4q c4h | e4q d4q c4h", lower: "c3q g3q c3h | c3q g3q c3h")
        let loudLeft = both.recorded(bpm: 60).map { RecordedNote(note: $0.note, velocity: $0.note < 60 ? 100 : 60, start: $0.start, duration: $0.duration) }
        XCTAssertEqual(RunReview(score: both, hand: .both, played: loudLeft, secondsPerBeat: 1).advice.first, .balance)
    }
}

final class PracticeSessionTests: XCTestCase {
    private func plan(_ minutes: Int, stars: [String: Int] = [:], journal: [String: PieceLog] = [:]) -> [SessionStep] {
        PracticeSession.plan(minutes: minutes, lessons: Course.lessons, drillLevels: Library.exerciseLevels, stars: stars, journal: journal,
                             completed: [], songBests: [:], fallbackSong: "twinkle")
    }

    func testANewLearnerWarmsUpLearnsAndPlays() {
        let steps = plan(20)
        guard case .warmUp = steps.first?.activity else { return XCTFail("starts with a warm-up") }
        XCTAssertEqual(steps.map(\.minutes).reduce(0, +), 20)
        XCTAssertTrue(steps.contains { $0.activity == .lesson(lessonID: "course-1") })
        XCTAssertEqual(steps.last?.activity, .fallingNotes(songID: "twinkle"))
    }

    func testLengthsAddUpAndLongSessionsReadAtSight() {
        let stars = Dictionary(uniqueKeysWithValues: Course.lessons.prefix(6).flatMap(\.pieces).map { ($0.id, 2) })
        for minutes in PracticeSession.lengths {
            let steps = plan(minutes, stars: stars)
            XCTAssertEqual(steps.map(\.minutes).reduce(0, +), minutes, "\(minutes)")
            XCTAssertTrue(steps.allSatisfy { $0.minutes >= 2 })
            XCTAssertEqual(steps.contains { if case .sightReading = $0.activity { true } else { false } }, minutes >= 30)
        }
        // A learnt piece is the game at the end.
        if case let .fallingNotes(id) = plan(20, stars: stars).last?.activity { XCTAssertNotNil(stars[id]) } else { XCTFail() }
    }
}

final class FallingScoreTests: XCTestCase {
    func testSongsFromScoresKeepTheScoreAndSectionsKnowWhereTheyStart() throws {
        let score = try Score(id: "s", title: "", upper: "c4w | d4w | e4w | f4w")
        let song = FallingSong(score: score, title: "s")
        XCTAssertEqual(song.score?.id, "s")
        let part = song.section(2...3)
        XCTAssertEqual(part.scoreOffset, 8)
        XCTAssertEqual(part.score?.id, "s")
        XCTAssertNil(FallingSong(piece: Library.songs[0], bpm: 90).score)
    }
}
