import Foundation
import XCTest
@testable import KeyraCore

final class InputAndStorageTests: XCTestCase {
    func testMIDIClockUsesPacketStamp() {
        // 1 tick = 1 µs here.
        let tick = 0.000_001
        XCTAssertEqual(MIDIClock.time(stamp: 9_990_000, hostNow: 10_000_000, uptimeNow: 50, secondsPerTick: tick), 49.99, accuracy: 1e-9)
        // 0 means "now"; stamps from the future or far in the past fall back to now.
        XCTAssertEqual(MIDIClock.time(stamp: 0, hostNow: 10_000_000, uptimeNow: 50, secondsPerTick: tick), 50)
        XCTAssertEqual(MIDIClock.time(stamp: 11_000_000, hostNow: 10_000_000, uptimeNow: 50, secondsPerTick: tick), 50)
        XCTAssertEqual(MIDIClock.time(stamp: 1, hostNow: 10_000_000, uptimeNow: 50, secondsPerTick: tick), 50)
    }

    func testHeldKeysReleaseOnlyWhenNoSourceHolds() {
        var keys = HeldKeys()
        keys.press(60, from: .midi)
        keys.press(60, from: .mouse)
        XCTAssertFalse(keys.release(60, from: .mouse), "the keyboard still holds it")
        XCTAssertEqual(keys.all, [60])
        XCTAssertTrue(keys.release(60, from: .midi))
        XCTAssertFalse(keys.release(60, from: .midi), "already released")
        XCTAssertTrue(keys.all.isEmpty)
    }

    func testSoundStopsOnlyWhenNobodyHoldsIt() {
        var sound = SoundHolders()
        sound.start(60, by: .playback)
        sound.start(60, by: .keyboard)
        XCTAssertFalse(sound.stop(60, by: .playback), "the player is still holding it")
        XCTAssertTrue(sound.stop(60, by: .keyboard))
        XCTAssertFalse(sound.stop(60, by: .keyboard), "a second release does nothing")
        XCTAssertFalse(sound.stop(62, by: .mouse), "never started")
        // A fast repeat: the new press is not cut off by a late release from another source.
        sound.start(64, by: .keyboard)
        XCTAssertFalse(sound.stop(64, by: .mouse))
        XCTAssertTrue(sound.isHeld(64))
    }

    func testLatencyMeter() {
        var meter = LatencyMeter(capacity: 4)
        XCTAssertNil(meter.percentile(0.5))
        for value in [100.0, 4, 6, 8, 10] { meter.record(value) }
        XCTAssertEqual(meter.samples, [4, 6, 8, 10], "only the newest samples are kept")
        XCTAssertEqual(meter.percentile(0.5), 8)
        XCTAssertEqual(meter.percentile(0.95), 10)
    }

    func testPracticeTimerCapsPauses() {
        var timer = PracticeTimer(maxGap: 10)
        XCTAssertEqual(timer.notePlayed(at: 100), 0, "the first note starts the clock")
        XCTAssertEqual(timer.notePlayed(at: 102), 2)
        XCTAssertEqual(timer.notePlayed(at: 160), 10)
        XCTAssertEqual(timer.notePlayed(at: 159.5), 0, "a note dated slightly earlier adds nothing")
        XCTAssertEqual(timer.notePlayed(at: 161), 1)
    }

    func testPlaybackScheduleEndsRepeatedNotesFirst() {
        let notes = [RecordedNote(note: 60, velocity: 80, start: 0, duration: 1),
                     RecordedNote(note: 60, velocity: 80, start: 1, duration: 1)]
        let events = PlaybackSchedule.events(for: notes)
        XCTAssertEqual(events.map(\.time), [0, 1, 1, 2])
        XCTAssertEqual(events[1].event, .off(note: 60))
        XCTAssertEqual(events[2].event, .on(note: 60, velocity: 80))
    }

    private func temporaryDirectory() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appending(path: "KeyraTests-\(UUID().uuidString)")
        addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        return url
    }

    private func take(_ name: String, at seconds: Double) -> Take {
        Take(name: name, date: Date(timeIntervalSince1970: seconds), notes: [RecordedNote(note: 60, velocity: 80, start: 0, duration: 1)])
    }

    func testStoreKeepsTakesInTheirOwnFiles() throws {
        let folder = try temporaryDirectory()
        let store = DataStore(directory: folder)
        XCTAssertEqual(try store.load(), PlayerData(), "nothing saved yet")

        var data = PlayerData()
        data.scores["shooter"] = 120
        data.takes = [take("new", at: 2), take("old", at: 1)]
        try store.saveNow(data)

        let progress = try JSONDecoder().decode(PlayerData.self, from: Data(contentsOf: folder.appending(path: "data.json")))
        XCTAssertTrue(progress.takes.isEmpty)
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: folder.appending(path: "takes").path).count, 2)
        XCTAssertEqual(try DataStore(directory: folder).load(), data)

        data.takes.removeLast()
        store.save(data)
        try store.saveNow(data)  // waits for the background save
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: folder.appending(path: "takes").path).count, 1)
        XCTAssertEqual(try DataStore(directory: folder).load(), data)
    }

    func testStoreMovesTakesOutOfOldFile() throws {
        let folder = try temporaryDirectory()
        var old = PlayerData()
        old.takes = [take("from version 1", at: 5)]
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try JSONEncoder().encode(old).write(to: folder.appending(path: "data.json"))

        let store = DataStore(directory: folder)
        let loaded = try store.load()
        XCTAssertEqual(loaded.takes, old.takes)
        try store.saveNow(loaded)

        let progress = try JSONDecoder().decode(PlayerData.self, from: Data(contentsOf: folder.appending(path: "data.json")))
        XCTAssertTrue(progress.takes.isEmpty)
        XCTAssertEqual(try DataStore(directory: folder).load().takes, old.takes)
        let backup = try JSONDecoder().decode(PlayerData.self, from: Data(contentsOf: folder.appending(path: "data-before-takes-folder.json")))
        XCTAssertEqual(backup.takes, old.takes, "the old file is kept for earlier versions")
    }
}
