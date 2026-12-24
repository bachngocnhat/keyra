import XCTest
@testable import KeyraCore

final class BackupTests: XCTestCase {
    private var root: URL!

    override func setUpWithError() throws {
        root = FileManager.default.temporaryDirectory.appending(path: "keyra-backup-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws { try? FileManager.default.removeItem(at: root) }

    func testRoundTripKeepsDataAndSetsTheOldFolderAside() throws {
        let home = root.appending(path: "Keyra")
        var data = PlayerData()
        data.scores["x"] = 321
        try DataStore(directory: home).saveNow(data)
        try FileManager.default.createDirectory(at: home.appending(path: "songs"), withIntermediateDirectories: true)
        try Data("song".utf8).write(to: home.appending(path: "songs/a.mid"))

        let file = root.appending(path: Backup.suggestedName())
        XCTAssertTrue(file.lastPathComponent.hasSuffix(".keyrabackup"))
        try Backup.archive(home, to: file)

        // Later the player changes things, then restores.
        data.scores["x"] = 5
        try DataStore(directory: home).saveNow(data)
        try FileManager.default.removeItem(at: home.appending(path: "songs/a.mid"))

        let unpacked = try Backup.unpack(file, into: root)
        let old = try Backup.replace(home, with: unpacked, keepingOldIn: root.appending(path: "Backups"))
        XCTAssertEqual(try DataStore(directory: home).load().scores["x"], 321)
        XCTAssertTrue(FileManager.default.fileExists(atPath: home.appending(path: "songs/a.mid").path))
        XCTAssertEqual(try DataStore(directory: old).load().scores["x"], 5)
        XCTAssertFalse(FileManager.default.fileExists(atPath: unpacked.path))
    }

    func testRejectsFilesThatAreNotBackups() throws {
        let junk = root.appending(path: "junk.keyrabackup")
        try Data("hello".utf8).write(to: junk)
        XCTAssertThrowsError(try Backup.unpack(junk, into: root)) { XCTAssertEqual($0 as? BackupError, .notABackup) }

        // A real zip without Keyra data in it.
        let other = root.appending(path: "other")
        try FileManager.default.createDirectory(at: other, withIntermediateDirectories: true)
        try Data("x".utf8).write(to: other.appending(path: "notes.txt"))
        let zip = root.appending(path: "other.keyrabackup")
        try Backup.archive(other, to: zip)
        XCTAssertThrowsError(try Backup.unpack(zip, into: root)) { XCTAssertEqual($0 as? BackupError, .notABackup) }
    }
}
