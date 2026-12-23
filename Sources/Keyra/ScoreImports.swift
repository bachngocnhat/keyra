import AppKit
import KeyraCore
import UniformTypeIdentifiers

/// Bringing in scores as MusicXML, for example a lesson from a book typed into MuseScore.
/// They stay in the data folder on this Mac, next to the progress file.
extension AppModel {
    static let importPrefix = "import-"

    static func loadImports(from folder: URL) -> [Score] {
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.creationDateKey])) ?? []
        return files.filter { $0.pathExtension == "musicxml" }
            .sorted { (try? $0.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? .distantPast
                < (try? $1.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? .distantPast }
            .compactMap { url in
                guard let data = try? Data(contentsOf: url) else { return nil }
                return try? MusicXML.read(data, id: importPrefix + url.deletingPathExtension().lastPathComponent,
                                          fallbackTitle: url.deletingPathExtension().lastPathComponent)
            }
    }

    /// Asks for a .musicxml, .xml or .mxl file and adds it to “Your scores”.
    func importScore() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = ["musicxml", "mxl", "xml"].compactMap { UTType(filenameExtension: $0) } + [.xml]
        panel.message = L("Chọn bản nhạc MusicXML (.musicxml, .mxl hoặc .xml), ví dụ xuất từ MuseScore.")
        guard panel.runModal() == .OK, let url = panel.url else { return }
        attempt(L("Không mở được bản nhạc")) {
            let data = url.pathExtension.lowercased() == "mxl" ? try Self.unpack(url) : try Data(contentsOf: url)
            let name = UUID().uuidString
            let score = try MusicXML.read(data, id: Self.importPrefix + name, fallbackTitle: url.deletingPathExtension().lastPathComponent)
            try FileManager.default.createDirectory(at: scoresFolder, withIntermediateDirectories: true)
            try data.write(to: scoresFolder.appending(path: "\(name).musicxml"), options: .atomic)
            courseImports.append(score)
        }
    }

    func removeImport(_ score: Score) {
        let name = String(score.id.dropFirst(Self.importPrefix.count))
        try? FileManager.default.removeItem(at: scoresFolder.appending(path: "\(name).musicxml"))
        courseImports.removeAll { $0.id == score.id }
    }

    /// A compressed MusicXML file is a zip; its container file names the score inside.
    private static func unpack(_ url: URL) throws -> Data {
        func unzip(_ arguments: [String]) throws -> Data {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/unzip")
            process.arguments = ["-p", url.path] + arguments
            let pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = Pipe()
            try process.run()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            guard process.terminationStatus == 0, !data.isEmpty else { throw MusicXML.ReadError.notXML }
            return data
        }
        let container = try unzip(["META-INF/container.xml"])
        guard let path = MusicXML.rootfilePath(container: container) else { throw MusicXML.ReadError.notXML }
        return try unzip([path])
    }
}
