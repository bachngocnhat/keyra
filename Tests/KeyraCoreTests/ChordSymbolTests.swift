import XCTest
@testable import KeyraCore

final class ChordSymbolTests: XCTestCase {
    func testReadsChordSymbols() throws {
        let c = try XCTUnwrap(Chord.parse("C"))
        XCTAssertEqual(c.chord, Chord(root: 0, quality: .major))
        XCTAssertNil(c.bass)
        XCTAssertEqual(Chord.parse("Am")?.chord, Chord(root: 9, quality: .minor))
        XCTAssertEqual(Chord.parse("G7")?.chord, Chord(root: 7, quality: .dominant7))
        XCTAssertEqual(Chord.parse("F#m")?.chord, Chord(root: 6, quality: .minor))
        XCTAssertEqual(Chord.parse("Bb")?.chord, Chord(root: 10, quality: .major))
        XCTAssertEqual(Chord.parse("Cmaj7")?.chord, Chord(root: 0, quality: .major7))
        XCTAssertEqual(Chord.parse("Dm7")?.chord, Chord(root: 2, quality: .minor7))
        let slash = try XCTUnwrap(Chord.parse("C/E"))
        XCTAssertEqual(slash.chord, Chord(root: 0, quality: .major))
        XCTAssertEqual(slash.bass, 4)
        XCTAssertNil(Chord.parse("H"))
        XCTAssertNil(Chord.parse("Cxyz"))
        XCTAssertNil(Chord.parse("C/"))
    }

    func testScoreKeepsChordSymbolsAtTheNextNote() throws {
        let score = try Score(id: "c", title: "", upper: "$C e4h g4h | $G7 f4h $C e4h", lower: "c3w | g2h c3h")
        XCTAssertEqual(score.chords.map(\.text), ["C", "G7", "C"])
        XCTAssertEqual(score.chords.map(\.start), [0, 4, 6])
        XCTAssertEqual(score.chord(at: 5)?.text, "G7")
        XCTAssertNil(try Score(id: "c", title: "", upper: "c4w").chord(at: 0))
        XCTAssertThrowsError(try Score(id: "c", title: "", upper: "$Q c4w"))
    }

    func testSameSymbolInBothHandsIsKeptOnce() throws {
        let score = try Score(id: "c", title: "", upper: "$C e4w", lower: "$C c3w")
        XCTAssertEqual(score.chords.count, 1)
    }

    func testCompingAcceptsAnyChordToneInTheLeftHand() throws {
        let score = try Score(id: "c", title: "", upper: "$C e4h g4h | $G7 f4h $C e4h",
                              lower: "c3h g3h | g2h c3h", comping: true)
        let left = try XCTUnwrap(score.notes.first { $0.staff == .lower })
        XCTAssertTrue(score.accepts(48, for: left))
        XCTAssertTrue(score.accepts(52, for: left))   // E3, part of C
        XCTAssertFalse(score.accepts(50, for: left))  // D3 is not
        let right = try XCTUnwrap(score.notes.first { $0.staff == .upper })
        XCTAssertFalse(score.accepts(67, for: right), "The melody is still read note for note")

        var practice = ScorePractice(score: score, hand: .left, mode: .wait)
        XCTAssertTrue(practice.press(40))   // E2 for C
        XCTAssertTrue(practice.press(55))   // G3, as written
        XCTAssertTrue(practice.press(41))   // F2 belongs to G7
        XCTAssertFalse(practice.press(38))  // D2 is not in C
        XCTAssertTrue(practice.press(43))   // G2 belongs to C
        XCTAssertTrue(practice.isFinished)
        XCTAssertEqual(practice.wrong, 1)

        var timed = ScorePractice(score: score, hand: .left, mode: .timed)
        XCTAssertEqual(timed.press(52, atBeat: 0.05), .perfect)
        XCTAssertNil(timed.press(50, atBeat: 2))
    }

    func testWithoutCompingTheWrittenNoteIsNeeded() throws {
        let score = try Score(id: "c", title: "", upper: "$C e4w", lower: "c3w")
        var practice = ScorePractice(score: score, hand: .left, mode: .wait)
        XCTAssertFalse(practice.press(52))
        XCTAssertTrue(practice.press(48))
    }

    func testRunReviewCountsChordTonesWhenComping() throws {
        let score = try Score(id: "c", title: "", bpm: 60, upper: "$C e4w", lower: "c3h g3h", comping: true)
        let played = [RecordedNote(note: 52, velocity: 70, start: 0, duration: 1.9),
                      RecordedNote(note: 55, velocity: 70, start: 2, duration: 1.9)]
        let review = RunReview(score: score, hand: .left, played: played, secondsPerBeat: 1)
        XCTAssertTrue(review.extras.isEmpty)
        XCTAssertEqual(review.notes.filter { $0.playedStart != nil }.count, 2)
    }

    func testWaveSixLeftHandMatchesTheChordSymbols() throws {
        let comping = try Course.makeSixthScores().filter(\.comping)
        XCTAssertGreaterThanOrEqual(comping.count, 16)
        for score in comping {
            XCTAssertFalse(score.chords.isEmpty, score.id)
            let first = try XCTUnwrap(score.notes.filter { !$0.isRest }.map(\.start).min(), score.id)
            XCTAssertLessThanOrEqual(try XCTUnwrap(score.chords.first, score.id).start, first + 0.001, score.id)
            // The suggested left hand only plays keys of the chord in force.
            for note in score.notes where note.staff == .lower {
                guard let pitch = note.pitch else { continue }
                let symbol = score.chord(at: note.start)
                XCTAssertTrue(symbol?.pitchClasses.contains(pitch % 12) ?? false,
                              "\(score.id): pitch \(pitch) at beat \(note.start) is not in \(symbol?.text ?? "no chord")")
            }
        }
    }
}
