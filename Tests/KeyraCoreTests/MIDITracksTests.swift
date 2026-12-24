import XCTest
@testable import KeyraCore

final class MIDITracksTests: XCTestCase {
    /// A type-1 file at 480 ticks a beat: a conductor track, then one track per list of (key, start beat, beats).
    private func file(tempo bpm: Int, meter: (Int, Int)?, tracks: [[(Int, Double, Double)]], channels: [Int]? = nil) -> Data {
        func chunk(_ body: [UInt8]) -> [UInt8] {
            let count = UInt32(body.count)
            return Array("MTrk".utf8) + [24, 16, 8, 0].map { UInt8((count >> UInt32($0)) & 0xFF) } + body
        }
        let micro = 60_000_000 / bpm
        var conductor: [UInt8] = [0x00, 0xFF, 0x51, 0x03, UInt8(micro >> 16 & 0xFF), UInt8(micro >> 8 & 0xFF), UInt8(micro & 0xFF)]
        if let (top, bottom) = meter {
            conductor += [0x00, 0xFF, 0x58, 0x04, UInt8(top), UInt8(bottom.trailingZeroBitCount), 24, 8]
        }
        conductor += [0x00, 0xFF, 0x2F, 0x00]
        var chunks = chunk(conductor)
        for (index, notes) in tracks.enumerated() {
            let channel = UInt8(channels?[index] ?? index)
            var events: [(Int, Int, [UInt8])] = []
            for (key, start, length) in notes {
                events.append((Int(start * 480), 1, [0x90 | channel, UInt8(key), 80]))
                events.append((Int((start + length) * 480), 0, [0x80 | channel, UInt8(key), 0]))
            }
            events.sort { ($0.0, $0.1) < ($1.0, $1.1) }
            var body: [UInt8] = []
            var previous = 0
            for (tick, _, bytes) in events {
                body += MIDIFile.variableLength(tick - previous) + bytes
                previous = tick
            }
            chunks += chunk(body + [0x00, 0xFF, 0x2F, 0x00])
        }
        let count = UInt8(tracks.count + 1)
        return Data(Array("MThd".utf8) + [0, 0, 0, 6, 0, 1, 0, count, 0x01, 0xE0] + chunks)
    }

    func testHandsComeFromTracksAndBarsFromTheFile() throws {
        // The left hand climbs above middle C and the right dips below it: tracks, not pitch, decide.
        let right = [(72, 3.0, 1.0), (59, 4.0, 2.0), (76, 6.0, 1.0)]
        let left = [(48, 3.0, 3.0), (62, 6.0, 1.0)]
        let song = try MIDIFile.readSong(file(tempo: 100, meter: (3, 4), tracks: [left, right]))
        XCTAssertEqual(song.bpm, 100)
        XCTAssertEqual(song.beatsPerBar, 3)
        XCTAssertTrue(song.handsFromTracks)
        XCTAssertEqual(song.notes.filter { $0.role == 0 }.map(\.note), [72, 59, 76])
        XCTAssertEqual(song.notes.filter { $0.role == 1 }.map(\.note), [48, 62])

        let falling = FallingSong(midi: song, id: "m", title: "M")
        XCTAssertEqual(falling.bpm, 100)
        XCTAssertEqual(falling.beatsPerBar, 3)
        // The first bar was empty and is left out, so the music starts on a bar line.
        XCTAssertEqual(falling.notes.map(\.start).min(), 0)
        XCTAssertEqual(falling.notes.first { $0.note == 59 }?.isRight, true)
        XCTAssertEqual(falling.notes.first { $0.note == 62 }?.isRight, false)
        XCTAssertTrue(falling.backing.isEmpty)
    }

    func testThirdPartIsPlayedAlong() throws {
        let song = try MIDIFile.readSong(file(tempo: 120, meter: nil, tracks: [[(40, 0, 1)], [(84, 0, 1)], [(64, 0, 1)]]))
        XCTAssertEqual(song.beatsPerBar, 4)
        let falling = FallingSong(midi: song, id: "m", title: "M")
        XCTAssertEqual(falling.notes.map(\.note).sorted(), [64, 84])
        XCTAssertEqual(falling.backing.map(\.note), [40])
    }

    func testOnePartSplitsAtMiddleC() throws {
        let song = try MIDIFile.readSong(file(tempo: 90, meter: (6, 8), tracks: [[(48, 0, 1.5), (67, 0, 1.5), (60, 1.5, 1.5)]]))
        XCTAssertFalse(song.handsFromTracks)
        XCTAssertEqual(song.beatsPerBar, 3)
        XCTAssertEqual(song.notes.filter { $0.role == 0 }.map(\.note), [67, 60])
    }

    func testOldReaderStillMergesInSeconds() throws {
        let notes = try MIDIFile.read(file(tempo: 120, meter: nil, tracks: [[(60, 0, 1)], [(48, 1, 1)]]))
        XCTAssertEqual(notes.map(\.note), [60, 48])
        XCTAssertEqual(notes[1].start, 0.5, accuracy: 0.001)
    }
}
