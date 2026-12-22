import XCTest
@testable import KeyraCore

final class CoreTests: XCTestCase {
    func testNames() {
        XCTAssertEqual(Note.nameWithOctave(60), "C4")
        XCTAssertEqual(Note.name(69, naming: .solfege), "La")
    }

    func testMIDIParsing() {
        XCTAssertEqual(MIDIParser.event(fromWord: 0x20903C64), .on(note: 60, velocity: 100))
        XCTAssertEqual(MIDIParser.event(fromWord: 0x20903C00), .off(note: 60))
        XCTAssertEqual(MIDIParser.event(fromWord: 0x20853C40), .off(note: 60))
        XCTAssertNil(MIDIParser.event(fromWord: 0x20B04040))
        XCTAssertNil(MIDIParser.event(fromWord: 0x10F80000))
    }

    func testComputerKeys() {
        XCTAssertEqual(ComputerKeyMap.note(forKeyCode: 0, baseNote: 60), 60)
        XCTAssertEqual(ComputerKeyMap.note(forKeyCode: 4, baseNote: 60), 69)
        XCTAssertEqual(ComputerKeyMap.label(forNote: 69, baseNote: 60), "H")
        XCTAssertNil(ComputerKeyMap.label(forNote: 59, baseNote: 60))
    }

    func testLayout() {
        let full = PianoLayout(range: PianoLayout.range(forKeyCount: 88))
        XCTAssertEqual(full.keys.count, 88)
        XCTAssertEqual(full.whiteCount, 52)
        for count in [25, 49, 61] {
            XCTAssertEqual(PianoLayout(range: PianoLayout.range(forKeyCount: count)).keys.count, count)
        }
        let small = PianoLayout(range: 60...84)
        XCTAssertEqual(small.note(atX: 1, y: 0.2), 61)
        XCTAssertEqual(small.note(atX: 1, y: 0.9), 62)
        XCTAssertNil(small.note(atX: 99, y: 0.5))
    }

    func testQuiz() {
        var quiz = NoteQuiz(includeBlackKeys: false, roll: 0)
        XCTAssertEqual(quiz.target, 60)
        XCTAssertFalse(quiz.answer(62))
        XCTAssertEqual(quiz.weakness[0], 1)
        XCTAssertTrue(quiz.answer(72, roll: 0))
        XCTAssertEqual(quiz.streak, 0)
        XCTAssertEqual(quiz.target, 62)
        XCTAssertEqual(quiz.accuracy, 0.5)
    }

    func testQuizPrefersWeakNotes() {
        let quiz = NoteQuiz(includeBlackKeys: false, weakness: [11: 8], roll: 0.5)
        XCTAssertEqual(quiz.target, 71)
    }

    func testScaleWaitsForRightKey() {
        var lesson = SequenceLesson.cMajorRightHand
        XCTAssertEqual(lesson.steps.count, 15)
        XCTAssertFalse(lesson.answer(61))
        XCTAssertEqual(lesson.index, 0)
        while let step = lesson.current { lesson.answer(step.note) }
        XCTAssertTrue(lesson.isFinished)
        XCTAssertEqual(lesson.mistakes, 1)
    }

    func testFallingGame() {
        var game = FallingNotesGame(notes: [60, 62, 64], bpm: 60, leadIn: 1)
        XCTAssertEqual(game.hit(60, at: 1.05), .perfect)
        XCTAssertEqual(game.hit(62, at: 2.15), .good)
        XCTAssertEqual(game.combo, 2)
        XCTAssertNil(game.hit(65, at: 3))
        XCTAssertEqual(game.combo, 0)
        game.expire(at: 4)
        XCTAssertTrue(game.isFinished)
        XCTAssertEqual(game.count(.missed), 1)
    }

    func testChords() {
        let c = Chord(root: 60, quality: .major)
        XCTAssertEqual(c.notes(inversion: 0), [60, 64, 67])
        XCTAssertEqual(c.notes(inversion: 1), [64, 67, 72])
        XCTAssertEqual(c.notes(inversion: 2), [67, 72, 76])
        XCTAssertEqual(Chord(root: 69, quality: .minor).symbol, "Am")
    }

    func testRecorder() {
        var recorder = NoteRecorder()
        recorder.handle(.on(note: 60, velocity: 90), at: 10)
        recorder.handle(.off(note: 60), at: 10.5)
        recorder.handle(.on(note: 64, velocity: 80), at: 11)
        XCTAssertEqual(recorder.notes(at: 12), [
            RecordedNote(note: 60, velocity: 90, start: 0, duration: 0.5),
            RecordedNote(note: 64, velocity: 80, start: 1, duration: 1),
        ])
    }

    func testJournalDropsOldNotes() {
        var journal = NoteRecorder(keepLast: 300)
        journal.handle(.on(note: 60, velocity: 90), at: 0)
        journal.handle(.off(note: 60), at: 1)
        journal.handle(.on(note: 62, velocity: 90), at: 400)
        XCTAssertEqual(journal.notes(at: 401).map(\.note), [62])
    }

    func testMIDIFile() {
        XCTAssertEqual(MIDIFile.variableLength(0x80), [0x81, 0x00])
        let bytes = [UInt8](MIDIFile.data(for: [RecordedNote(note: 60, velocity: 100, start: 0, duration: 0.5)]))
        XCTAssertEqual(Array(bytes.prefix(14)), [0x4D, 0x54, 0x68, 0x64, 0, 0, 0, 6, 0, 0, 0, 1, 1, 0xE0])
        XCTAssertEqual(Array(bytes.suffix(13)), [0x00, 0x90, 60, 100, 0x83, 0x60, 0x80, 60, 0, 0x00, 0xFF, 0x2F, 0x00])
        XCTAssertEqual(Int(bytes[21]), bytes.count - 22)
    }
}
