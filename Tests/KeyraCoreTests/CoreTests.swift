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
        XCTAssertEqual(MIDIParser.event(fromWord: 0x20B04040), .pedal(down: true))
        XCTAssertNil(MIDIParser.event(fromWord: 0x20B00740))
        XCTAssertNil(MIDIParser.event(fromWord: 0x10F80000))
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

    func testFallingGame() {
        var game = FallingNotesGame(
            piece: Piece(id: "t", title: "", steps: [Step([60]), Step([62]), Step([64])]), bpm: 60, leadIn: 1)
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

    func testLessonWaitsForWholeChord() {
        var lesson = SequenceLesson(steps: [Step([60, 64]), Step([62])])
        XCTAssertFalse(lesson.answer(61))
        XCTAssertTrue(lesson.answer(64))
        XCTAssertEqual(lesson.index, 0)
        lesson.answer(60)
        XCTAssertEqual(lesson.index, 1)
        lesson.answer(62)
        XCTAssertTrue(lesson.isFinished)
        XCTAssertEqual(lesson.mistakes, 1)
    }

    func testLibraryIsConsistent() {
        let pieces = Library.exercises + Library.songs
        XCTAssertEqual(Set(pieces.map(\.id)).count, pieces.count)
        for piece in pieces {
            for step in piece.steps {
                XCTAssertTrue(step.fingers.isEmpty || step.fingers.count == step.notes.count, piece.id)
                XCTAssertTrue(step.notes.allSatisfy { (36...96).contains($0) }, piece.id)
            }
        }
        for id in ["five-right", "five-left", "hanon-right", "hanon-left", "thirds-right", "weak-right", "weak-left"] {
            XCTAssertGreaterThan(Library.exercises.first { $0.id == id }!.steps.count, 15, id)
        }
        XCTAssertEqual(Library.exercises.first { $0.id == "hanon-right" }!.steps.prefix(9).map { $0.notes[0] },
                       [60, 64, 65, 67, 69, 67, 65, 64, 62])
        // Complete songs fill whole 4/4 bars.
        for song in Library.songs {
            XCTAssertEqual(song.steps.map(\.beats).reduce(0, +).truncatingRemainder(dividingBy: 4), 0, song.id)
        }
    }

    func testScales() {
        XCTAssertEqual(ScaleKind.major.piece(root: 67).steps.prefix(8).map { $0.notes[0] }, [67, 69, 71, 72, 74, 76, 78, 79])
        XCTAssertEqual(ScaleKind.major.piece(root: 65).steps[3].fingers, [4])
        XCTAssertEqual(ScaleKind.blues.piece(root: 60).steps[0].fingers, [])
    }

    func testChordIdentification() {
        XCTAssertEqual(Chord.identify([60, 64, 67]), "C")
        XCTAssertEqual(Chord.identify([64, 67, 72]), "C/E")
        XCTAssertEqual(Chord.identify([57, 60, 64, 67]), "Am7")
        XCTAssertNil(Chord.identify([60, 61]))
        XCTAssertNil(Chord.identify([]))
        for quality in Chord.Quality.allCases {
            let chord = Chord(root: 60, quality: quality)
            for inversion in 0..<chord.inversionCount {
                let notes = chord.notes(inversion: inversion)
                XCTAssertEqual(notes, notes.sorted())
                XCTAssertEqual(chord.fingers(inversion: inversion, hand: .left).count, notes.count)
            }
        }
    }

    func testProgressions() {
        XCTAssertEqual(Progression.all[0].chords(key: 0).map(\.symbol), ["C", "G", "Am", "F"])
        XCTAssertEqual(Progression.all[0].chords(key: 7).map(\.symbol), ["G", "D", "Em", "C"])
        for progression in Progression.all {
            for key in 0..<12 {
                let chords = progression.chords(key: key)
                for (chord, notes) in zip(chords, Harmony.voicings(chords)) {
                    XCTAssertEqual(Set(notes.map(Note.pitchClass)), chord.pitchClasses)
                }
            }
        }
        XCTAssertEqual(Harmony.signature(position: 1), "1 dấu thăng")
        XCTAssertEqual(Harmony.signature(position: 11), "1 dấu giáng")
    }

    func testShooter() {
        var game = ShooterGame()
        game.update(at: 1) { 60 }
        XCTAssertEqual(game.enemies.count, 1)
        XCTAssertFalse(game.shoot(62))
        XCTAssertTrue(game.shoot(72))
        XCTAssertEqual(game.score, 10)
        for second in 2..<60 { game.update(at: Double(second)) { 60 } }
        XCTAssertTrue(game.isOver)
        XCTAssertEqual(game.lives, 0)
    }

    func testEcho() {
        var game = EchoGame(melody: [60, 64])
        XCTAssertEqual(game.answer(60), .correct)
        XCTAssertEqual(game.answer(62), .wrong)
        XCTAssertEqual(game.answer(60), .correct)
        XCTAssertEqual(game.answer(64), .roundComplete)
        XCTAssertEqual(game.melody.count, 3)
        XCTAssertEqual(game.score, 1)
    }

    func testEvennessAndRhythm() {
        var even = Evenness(), uneven = Evenness()
        [0, 0.5, 1, 1.5].forEach { even.add($0) }
        [0, 0.2, 1, 1.5].forEach { uneven.add($0) }
        XCTAssertEqual(even.value, 1, accuracy: 0.001)
        XCTAssertEqual(even.notesPerSecond, 2, accuracy: 0.001)
        XCTAssertLessThan(uneven.score, even.score)
        XCTAssertEqual(Rhythm.accuracy(taps: [0.05, 1.02], onsets: [0, 1], tolerance: 0.1), 1)
        XCTAssertEqual(Rhythm.accuracy(taps: [0, 0.5, 1, 1.5], onsets: [0, 1], tolerance: 0.1), 0.5)
        XCTAssertEqual(Rhythm.accuracy(taps: [], onsets: [0, 1], tolerance: 0.1), 0)
        XCTAssertEqual(Rhythm.offset(taps: [0.03, 0.54, 1.04], interval: 0.5), 0.04, accuracy: 0.001)
    }

    func testStaff() {
        XCTAssertEqual(Staff.position(of: 64, clef: .treble), 0)
        XCTAssertEqual(Staff.position(of: 60, clef: .treble), -2)
        XCTAssertEqual(Staff.position(of: 77, clef: .treble), 8)
        XCTAssertEqual(Staff.position(of: 57, clef: .bass), 8)
        XCTAssertEqual(Staff.position(of: 60, clef: .bass), 10)
    }

    func testMIDIRoundTrip() throws {
        let notes = [RecordedNote(note: 60, velocity: 100, start: 0, duration: 0.5),
                     RecordedNote(note: 64, velocity: 80, start: 0.5, duration: 0.25)]
        XCTAssertEqual(try MIDIFile.read(MIDIFile.data(for: notes)), notes)
        XCTAssertThrowsError(try MIDIFile.read(Data([1, 2, 3])))
        XCTAssertThrowsError(try MIDIFile.read(MIDIFile.data(for: notes).dropLast(6)))
    }

    func testMIDITempoChangeAndRunningStatus() throws {
        // 96 ticks per beat; the tempo halves (1 s per beat) after the first beat.
        let track: [UInt8] = [0, 0x90, 60, 100, 0x60, 60, 0, 0, 0xFF, 0x51, 3, 0x0F, 0x42, 0x40,
                              0, 0x90, 62, 100, 0x60, 62, 0, 0, 0xFF, 0x2F, 0]
        let file = Array("MThd".utf8) + [0, 0, 0, 6, 0, 0, 0, 1, 0, 96] + Array("MTrk".utf8) + [0, 0, 0, UInt8(track.count)] + track
        let notes = try MIDIFile.read(Data(file))
        XCTAssertEqual(notes.map(\.note), [60, 62])
        XCTAssertEqual(notes.map(\.start), [0, 0.5])
        XCTAssertEqual(notes.map(\.duration), [0.5, 1])
    }

    func testPieceFromRecording() {
        let piece = Piece(id: "x", title: "", recorded: [
            RecordedNote(note: 64, velocity: 90, start: 0.01, duration: 0.5),
            RecordedNote(note: 60, velocity: 90, start: 0, duration: 0.5),
            RecordedNote(note: 62, velocity: 90, start: 1, duration: 0.5),
        ])
        XCTAssertEqual(piece.steps.map(\.notes), [[60, 64], [62]])
        XCTAssertEqual(piece.recorded(bpm: 120).last!.start, 1, accuracy: 0.001)
    }

    func testTakeEditing() {
        let take = Take(name: "", notes: [RecordedNote(note: 60, velocity: 90, start: 0.13, duration: 0.5)])
        XCTAssertEqual(take.transposed(by: 2)[0].note, 62)
        XCTAssertEqual(take.quantized(bpm: 120)[0].start, 0.125, accuracy: 0.0001)
    }

    func testOldSaveFileStillLoads() throws {
        let old = #"{"weakness":{"4":2},"bestGameScore":900,"takes":[]}"#
        let data = try JSONDecoder().decode(PlayerData.self, from: Data(old.utf8))
        XCTAssertEqual(data.weakness, [4: 2])
        XCTAssertEqual(data.scores["fallingNotes"], 900)
        XCTAssertEqual(try JSONDecoder().decode(PlayerData.self, from: JSONEncoder().encode(data)), data)
    }

    func testStreak() {
        var data = PlayerData()
        let today = Date()
        for offset in [1, 2, 4] {
            data.updateDay(today.addingTimeInterval(-86400 * Double(offset))) { $0.seconds = 60 }
        }
        XCTAssertEqual(data.streak(today: today), 2)
        data.updateDay(today) { $0.seconds = 1 }
        XCTAssertEqual(data.streak(today: today), 3)
    }
}
