import Foundation

/// Keeps progress in `data.json` and each recording in its own file under `takes/`,
/// so a save only rewrites what changed. Files are written on a background queue.
///
/// Files from earlier versions kept the recordings inside `data.json`; they are moved out on the first save.
public final class DataStore: @unchecked Sendable {
    public let directory: URL
    /// Called on the main queue when a background save fails.
    public var onError: (@Sendable (Error) -> Void)?

    private let queue = DispatchQueue(label: "Keyra.DataStore")
    // Only touched on `queue`.
    private var savedTakes: [UUID: Take] = [:]
    private var savedProgress: Data?

    public init(directory: URL) { self.directory = directory }

    private var dataURL: URL { directory.appending(path: "data.json") }
    private var takesURL: URL { directory.appending(path: "takes", directoryHint: .isDirectory) }
    private func url(for id: UUID) -> URL { takesURL.appending(path: "\(id.uuidString).json") }

    /// Reads everything. A missing folder is a first launch, not an error.
    public func load() throws -> PlayerData {
        try queue.sync {
            var data = PlayerData()
            if FileManager.default.fileExists(atPath: dataURL.path) {
                data = try JSONDecoder().decode(PlayerData.self, from: Data(contentsOf: dataURL))
            }
            // Recordings still inside data.json are written out on the next save.
            // Keep a copy of the old file first, so an earlier version of the app can still be used.
            let legacy = data.takes
            let backup = directory.appending(path: "data-before-takes-folder.json")
            if !legacy.isEmpty, !FileManager.default.fileExists(atPath: backup.path) {
                try FileManager.default.copyItem(at: dataURL, to: backup)
            }
            var takes = Dictionary(legacy.map { ($0.id, $0) }) { first, _ in first }
            savedTakes = [:]
            if let files = try? FileManager.default.contentsOfDirectory(at: takesURL, includingPropertiesForKeys: nil) {
                for file in files where file.pathExtension == "json" {
                    let take = try JSONDecoder().decode(Take.self, from: Data(contentsOf: file))
                    takes[take.id] = take
                    savedTakes[take.id] = take
                }
            }
            data.takes = takes.values.sorted { $0.date > $1.date }
            savedProgress = legacy.isEmpty ? try? Self.encodeProgress(data) : nil
            return data
        }
    }

    /// Saves in the background. Later calls see the result of earlier ones.
    public func save(_ data: PlayerData) {
        queue.async { [self] in
            do { try write(data) } catch {
                let report = onError
                DispatchQueue.main.async { report?(error) }
            }
        }
    }

    /// Saves before returning, after any background save still running. Use when the app quits.
    public func saveNow(_ data: PlayerData) throws {
        try queue.sync { try write(data) }
    }

    private static func encodeProgress(_ data: PlayerData) throws -> Data {
        var progress = data
        progress.takes = []
        return try JSONEncoder().encode(progress)
    }

    private func write(_ data: PlayerData) throws {
        try FileManager.default.createDirectory(at: takesURL, withIntermediateDirectories: true)
        // Recordings first, so data.json never drops a take that is not yet on disk.
        let current = Dictionary(data.takes.map { ($0.id, $0) }) { first, _ in first }
        for (id, take) in current where savedTakes[id] != take {
            try JSONEncoder().encode(take).write(to: url(for: id), options: .atomic)
            savedTakes[id] = take
        }
        let progress = try Self.encodeProgress(data)
        if progress != savedProgress {
            try progress.write(to: dataURL, options: .atomic)
            savedProgress = progress
        }
        for id in savedTakes.keys where current[id] == nil {
            try? FileManager.default.removeItem(at: url(for: id))
            savedTakes[id] = nil
        }
    }
}
