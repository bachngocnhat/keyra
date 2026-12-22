import Foundation
import KeyraCore

struct SavedData: Codable {
    var weakness: [Int: Int] = [:]
    var bestGameScore = 0
    var takes: [Take] = []
}

/// Progress and recordings, kept as JSON in Application Support.
enum Store {
    private static var url: URL {
        URL.applicationSupportDirectory.appending(path: "Keyra/data.json")
    }

    static func load() throws -> SavedData {
        guard FileManager.default.fileExists(atPath: url.path) else { return SavedData() }
        return try JSONDecoder().decode(SavedData.self, from: Data(contentsOf: url))
    }

    static func save(_ data: SavedData) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(data).write(to: url, options: .atomic)
    }
}
