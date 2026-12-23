import Foundation
import XCTest
@testable import KeyraCore

final class PracticeJournalTests: XCTestCase {
    private let piece = try! Score(id: "j", title: "", upper: "c4q d4q e4q f4q | g4q f4q e4q d4q | c4q d4q e4q f4q | c4w")

    /// Plays the piece in time, rushing in bar `rushBar` and hitting a wrong key in bar `slipBar`.
    private func attempt(rushBar: Int?, slipBar: Int?, skipping: Int = 0) -> ScorePractice {
        var practice = ScorePractice(score: piece, hand: .both, mode: .timed)
        for (index, target) in practice.targets.enumerated() where index >= skipping {
            let bar = piece.bar(at: target.start)
            if bar == slipBar { practice.press(target.pitch + 1, atBeat: target.start) }
            practice.press(target.pitch, atBeat: target.start + (bar == rushBar ? -0.3 : 0))
        }
        practice.expire(atBeat: piece.length + 1)
        return practice
    }

    func testFindsTroubleBarsAndRushing() {
        var log = PieceLog()
        for _ in 0..<3 { log.record(attempt(rushBar: 2, slipBar: 1), score: piece, tempo: 1, hand: .both, isSection: false, stars: 2) }
        XCTAssertEqual(log.attempts.count, 3)
        XCTAssertEqual(log.attempts[0].bars[1]?.wrong, 4)
        XCTAssertEqual(log.attempts[0].bars[2]?.early, 4)
        XCTAssertEqual(log.troubleBars, [1])
        XCTAssertEqual(log.advice, [.troubleBar(1, mistakes: 12), .rushes(bar: 2)])
    }

    func testNoticesProgressAndSteadiness() {
        var log = PieceLog()
        for skipping in [6, 3, 0] {
            log.record(attempt(rushBar: nil, slipBar: nil, skipping: skipping), score: piece, tempo: 1, hand: .both, isSection: false, stars: 1)
        }
        guard case let .improving(from, to)? = log.advice.last else { return XCTFail("\(log.advice)") }
        XCTAssertEqual(to, 1)
        XCTAssertLessThan(from, 0.7)

        var clean = PieceLog()
        for _ in 0..<2 { clean.record(attempt(rushBar: nil, slipBar: nil), score: piece, tempo: 1, hand: .both, isSection: false, stars: 3) }
        XCTAssertEqual(clean.advice, [.steady])
    }

    func testKeepsOnlyRecentTriesAndSurvivesSaving() throws {
        var log = PieceLog()
        for _ in 0..<(PieceLog.keptAttempts + 5) {
            log.record(attempt(rushBar: nil, slipBar: 3), score: piece, tempo: 0.8, hand: .right, isSection: true, stars: 0)
        }
        XCTAssertEqual(log.attempts.count, PieceLog.keptAttempts)
        var data = PlayerData()
        data.journal["j"] = log
        let copy = try JSONDecoder().decode(PlayerData.self, from: JSONEncoder().encode(data))
        XCTAssertEqual(copy.journal, data.journal)
        // Older files without a notebook still open.
        let old = try JSONDecoder().decode(PlayerData.self, from: Data("{}".utf8))
        XCTAssertTrue(old.journal.isEmpty)
    }

    func testPerformIsGradedInTime() {
        var practice = ScorePractice(score: piece, hand: .both, mode: .perform)
        XCTAssertTrue(practice.mode.isTimed)
        XCTAssertEqual(practice.press(60, atBeat: 0.05), .perfect)
        XCTAssertEqual(practice.offsets[0] ?? 0, 0.05, accuracy: 0.0001)
    }

    func testSectionsAndAccompanimentTiming() throws {
        let score = try Score(id: "s", title: "", upper: "c5w | d5w", lower: "c3h g3h | b2w")
        let part = score.accompaniment(bpm: 60, for: .right, from: 4, to: 8)
        XCTAssertEqual(part.map(\.note), [47])
        XCTAssertEqual(part.first?.start, 0)
        let practice = ScorePractice(score: score, hand: .both, mode: .wait, from: 4, to: 8)
        XCTAssertEqual(practice.targets.map(\.pitch).sorted(), [47, 74])
    }
}
