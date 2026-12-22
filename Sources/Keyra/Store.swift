import Foundation
import KeyraCore

/// Progress and recordings, kept as JSON in Application Support.
enum Store {
    private static var url: URL {
        URL.applicationSupportDirectory.appending(path: "Keyra/data.json")
    }

    static func load() throws -> PlayerData {
        guard FileManager.default.fileExists(atPath: url.path) else { return PlayerData() }
        return try JSONDecoder().decode(PlayerData.self, from: Data(contentsOf: url))
    }

    static func save(_ data: PlayerData) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(data).write(to: url, options: .atomic)
    }
}
