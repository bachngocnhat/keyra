@testable import KeyraCore
import XCTest

final class DrillEvennessTests: XCTestCase {
    private func onsets(_ times: [Double], velocities: [Int]? = nil, fingers: [Int]? = nil) -> [DrillEvenness.Onset?] {
        times.indices.map { DrillEvenness.Onset(time: times[$0], velocity: velocities?[$0] ?? 80, finger: fingers?[$0]) }
    }

    func testSteadyPlayingScoresHigh() {
        let times = (0..<12).map { Double($0) * 0.5 }
        let result = DrillEvenness.measure(beats: Array(repeating: 1, count: 12), onsets: onsets(times))!
        XCTAssertEqual(result.timing, 1, accuracy: 0.001)
        XCTAssertEqual(result.tempo, 120, accuracy: 0.01)
        XCTAssertNil(result.touch, "the same loudness everywhere means a mouse")
        XCTAssertTrue(result.isEven)
    }

    func testRushingIsNoticed() {
        var time = 0.0
        var times: [Double] = []
        for index in 0..<16 {
            times.append(time)
            time += index < 8 ? 0.6 : 0.45
        }
        let result = DrillEvenness.measure(beats: Array(repeating: 1, count: 16), onsets: onsets(times))!
        XCTAssertGreaterThan(result.drift, 0.2)
        XCTAssertLessThan(result.timing, 0.9)
    }

    func testWeakFingerAndShortRuns() {
        let fingers = Array(repeating: [1, 2, 3, 4, 5], count: 3).flatMap { $0 }
        let velocities = fingers.map { $0 == 4 ? 50 : 85 }
        let result = DrillEvenness.measure(beats: Array(repeating: 0.5, count: 15),
                                           onsets: onsets((0..<15).map { Double($0) * 0.25 }, velocities: velocities, fingers: fingers))!
        XCTAssertEqual(result.weakFinger, 4)
        XCTAssertNotNil(result.touch)
        XCTAssertNil(DrillEvenness.measure(beats: [1, 1, 1], onsets: onsets([0, 1, 2])))
    }

    func testGoalAndTransposing() {
        XCTAssertEqual(DrillEvenness.goal(best: 84, measured: nil), 85)
        XCTAssertEqual(DrillEvenness.goal(best: nil, measured: 91.7), 95)
        XCTAssertNil(DrillEvenness.goal(best: nil, measured: nil))
        let piece = Library.exercises.first { $0.id == "five-right" }!
        let inD = piece.transposed(by: 2)
        XCTAssertEqual(inD.steps.prefix(5).map { $0.notes[0] }, [62, 64, 66, 67, 69])
        XCTAssertEqual(inD.steps.map(\.fingers), piece.steps.map(\.fingers))
        XCTAssertEqual(inD.id, piece.id)
        XCTAssertTrue(Library.exerciseLevels.prefix(3).allSatisfy(\.transposes))
        XCTAssertFalse(Library.exerciseLevels[3].transposes)
    }
}

final class FallingNotesTests: XCTestCase {
    func testSongFromScoreSplitsHandsAndJoinsTies() throws {
        let score = try Score(id: "t", title: "t", bpm: 60, upper: "c4h~ c4h | e4q'3 f4q g4h", lower: "c3w | c3w")
        let song = FallingSong(score: score, title: "t")
        XCTAssertEqual(song.notes.filter(\.isRight).map(\.note), [60, 64, 65, 67])
        XCTAssertEqual(song.notes.first { $0.isRight }!.length, 4, "the tie makes one whole note")
        XCTAssertEqual(song.notes.first { $0.note == 64 }!.finger, 3)
        XCTAssertEqual(song.notes.filter { !$0.isRight }.count, 2)
        XCTAssertEqual(song.length, 8)

        let right = FallingNotesGame(song: song, hand: .right, difficulty: .hard, leadIn: 2)
        XCTAssertEqual(right.items.count, 4)
        XCTAssertEqual(right.accompaniment.map(\.note), [48, 48], "the app plays the left hand")
        XCTAssertEqual(right.items[1].time, 2 + 4, accuracy: 0.0001)
        let slower = FallingNotesGame(song: song, hand: .both, difficulty: .easy, leadIn: 2)
        XCTAssertEqual(slower.items.count, 6)
        XCTAssertTrue(slower.accompaniment.isEmpty)
        XCTAssertGreaterThan(slower.items.last!.time, right.items.last!.time)
    }

    func testCoursePiecesAllBecomeSongs() {
        for lesson in Course.lessons {
            for score in lesson.pieces {
                let song = FallingSong(score: score, title: score.title)
                XCTAssertFalse(song.notes.isEmpty, score.id)
                XCTAssertTrue(song.notes.allSatisfy { $0.length > 0 }, score.id)
            }
        }
    }

    func testWaitingRoundStopsAndNeverMisses() {
        let song = FallingSong(piece: Piece(id: "p", title: "", steps: [Step([60]), Step([62, 64])]), bpm: 60)
        var game = FallingNotesGame(song: song, hand: .both, difficulty: .wait, leadIn: 1)
        let first = game.items[0].time
        XCTAssertNil(game.waitingTime(at: first - 0.1))
        XCTAssertEqual(game.waitingTime(at: first + 5), first)
        XCTAssertEqual(game.expire(at: 100), 0)
        XCTAssertNil(game.hit(65, at: first + 5))
        XCTAssertEqual(game.wrongPresses, 1)
        XCTAssertEqual(game.hit(60, at: first + 5), .perfect)
        let chord = game.items[1].time
        XCTAssertEqual(game.hit(62, at: chord), .perfect)
        XCTAssertEqual(game.waitingTime(at: chord + 1), chord, "the chord still needs its second note")
        game.hit(64, at: chord + 1)
        XCTAssertTrue(game.isFinished)
        XCTAssertEqual(game.accuracy, 0.75, accuracy: 0.001)
    }

    func testComboMultiplierAndStars() {
        let steps = (0..<30).map { _ in Step([60]) }
        var game = FallingNotesGame(song: FallingSong(piece: Piece(id: "p", title: "", steps: steps), bpm: 60), hand: .both, difficulty: .hard, leadIn: 1)
        let beat = game.beat
        for index in 0..<30 { game.hit(60, at: 1 + Double(index) * beat) }
        XCTAssertEqual(game.multiplier, 3)
        XCTAssertEqual(game.bestCombo, 30)
        XCTAssertEqual(game.stars, 3)
        XCTAssertEqual(game.score, 9 * 100 + 15 * 200 + 6 * 300)
        XCTAssertEqual(SongBest(score: 10, stars: 3, accuracy: 70).merged(with: SongBest(score: 20, stars: 1, accuracy: 90)),
                       SongBest(score: 20, stars: 3, accuracy: 90))
    }

    func testLongNotesForgiveLatePresses() {
        let song = FallingSong(piece: Piece(id: "p", title: "", steps: [Step([60], beats: 4), Step([62], beats: 0.25), Step([64], beats: 4)]), bpm: 60)
        var game = FallingNotesGame(song: song, hand: .both, difficulty: .normal, leadIn: 1)
        let (long, short) = (game.items[0], game.items[1])
        // Half a second late on a long note still counts, and says it was late.
        XCTAssertEqual(game.hit(60, at: long.time + 0.45), .good)
        XCTAssertGreaterThan(game.items[0].offset!, 0)
        // A short note has no such grace.
        game.expire(at: short.time + FallingDifficulty.normal.goodWindow + 0.05)
        XCTAssertEqual(game.items[1].result, .missed)
        // Slightly early counts too.
        XCTAssertEqual(game.hit(64, at: game.items[2].time - 0.2), .good)
        XCTAssertLessThan(game.items[2].offset!, 0)
        XCTAssertEqual(game.accuracy, 2.0 / 3, accuracy: 0.001)
    }

    func testOldDataStillLoads() throws {
        let data = try JSONDecoder().decode(PlayerData.self, from: Data(#"{"scores":{"fallingNotes":5}}"#.utf8))
        XCTAssertEqual(data.scores["fallingNotes"], 5)
        XCTAssertTrue(data.drillTempo.isEmpty)
        XCTAssertTrue(data.songBests.isEmpty)
        var next = data
        next.drillTempo["five-right"] = 90
        next.songBests["twinkle"] = SongBest(score: 1, stars: 2, accuracy: 80)
        let back = try JSONDecoder().decode(PlayerData.self, from: JSONEncoder().encode(next))
        XCTAssertEqual(back, next)
    }

    func testSectionsForLoopPractice() throws {
        let score = try Score(id: "s", title: "", pickup: 1, upper: "g4q | c5q d5q e5q f5q | g5w | a5h b5h | c6h.")
        let song = FallingSong(score: score, title: "s")
        XCTAssertEqual(song.pickup, 1)
        XCTAssertEqual(song.barCount, 5)
        XCTAssertEqual(song.barStart(2), 5)
        let part = song.section(1...2)
        XCTAssertEqual(part.notes.map(\.note), [72, 74, 76, 77, 79])
        XCTAssertEqual(part.notes.first?.start, 0)
        XCTAssertEqual(part.pickup, 0)
        XCTAssertEqual(part.firstBar, 1)
        let game = FallingNotesGame(song: part, hand: .both, difficulty: .normal)
        XCTAssertEqual(game.items.count, 5)
        XCTAssertEqual(game.firstBar, 1)
    }

    func testSongFromMIDINotes() {
        let notes = [RecordedNote(note: 48, velocity: 70, start: 1, duration: 0.5), RecordedNote(note: 64, velocity: 90, start: 1.5, duration: 0.25)]
        let song = FallingSong(recorded: notes, id: "m", title: "m")
        XCTAssertEqual(song.notes.map(\.start), [0, 0.5])
        XCTAssertEqual(song.notes.map(\.isRight), [false, true])
        XCTAssertEqual(song.bpm, 60)
    }
}
