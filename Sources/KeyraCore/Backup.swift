import Foundation

public enum BackupError: LocalizedError, Equatable {
    case archiveFailed(String)
    case notABackup

    public var errorDescription: String? {
        switch self {
        case .archiveFailed(let detail): return L("Không đóng gói được dữ liệu: \(detail)")
        case .notABackup: return L("File này không phải bản sao lưu của Keyra.")
        }
    }
}

/// Copies the whole data folder (progress, recordings, imported scores and songs, plug-in settings) into one
/// zip file and back. A restore first sets the current folder aside, so nothing is lost if it was a mistake.
public enum Backup {
    public static let fileExtension = "keyrabackup"

    /// A file name such as `Keyra 2026-12-24.keyrabackup`.
    public static func suggestedName(on date: Date = Date()) -> String {
        let format = Date.ISO8601FormatStyle().year().month().day()
        return "Keyra \(date.formatted(format)).\(fileExtension)"
    }

    /// Zips the contents of `folder` into `file`, replacing it.
    public static func archive(_ folder: URL, to file: URL) throws {
        try? FileManager.default.removeItem(at: file)
        try ditto(["-c", "-k", "--norsrc", folder.path, file.path])
    }

    /// Unzips a backup into a new folder inside `scratch` and checks it holds Keyra data. Returns that folder.
    public static func unpack(_ file: URL, into scratch: URL) throws -> URL {
        let folder = scratch.appending(path: "restore-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        do { try ditto(["-x", "-k", file.path, folder.path]) } catch {
            try? FileManager.default.removeItem(at: folder)
            throw BackupError.notABackup
        }
        let data = folder.appending(path: "data.json")
        let takes = folder.appending(path: "takes")
        guard FileManager.default.fileExists(atPath: data.path) || FileManager.default.fileExists(atPath: takes.path),
              (try? DataStore(directory: folder).load()) != nil else {
            try? FileManager.default.removeItem(at: folder)
            throw BackupError.notABackup
        }
        return folder
    }

    /// Moves what is in `folder` to a new dated folder in `keep`, then moves the unpacked backup in.
    /// Returns where the old data went.
    @discardableResult
    public static func replace(_ folder: URL, with unpacked: URL, keepingOldIn keep: URL, on date: Date = Date()) throws -> URL {
        let manager = FileManager.default
        let stamp = date.formatted(Date.ISO8601FormatStyle().year().month().day().time(includingFractionalSeconds: false))
            .replacingOccurrences(of: ":", with: "-")
        let old = keep.appending(path: "Before restore \(stamp)", directoryHint: .isDirectory)
        try manager.createDirectory(at: old, withIntermediateDirectories: true)
        try manager.createDirectory(at: folder, withIntermediateDirectories: true)
        for item in try manager.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil) {
            try manager.moveItem(at: item, to: old.appending(path: item.lastPathComponent))
        }
        for item in try manager.contentsOfDirectory(at: unpacked, includingPropertiesForKeys: nil) {
            try manager.moveItem(at: item, to: folder.appending(path: item.lastPathComponent))
        }
        try? manager.removeItem(at: unpacked)
        return old
    }

    private static func ditto(_ arguments: [String]) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
        process.arguments = arguments
        let errors = Pipe()
        process.standardError = errors
        process.standardOutput = FileHandle.nullDevice
        try process.run()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else {
            let text = String(decoding: errors.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
            throw BackupError.archiveFailed(text.trimmingCharacters(in: .whitespacesAndNewlines))
        }
    }
}
