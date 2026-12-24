import AppKit
import KeyraCore
import UniformTypeIdentifiers

/// MIDI and MusicXML files opened straight into Falling Notes. A copy stays in the data folder,
/// so the song is still on the shelf next time.
extension AppModel {
    static let songFilePrefix = "file-"
    static let songFileTypes: [UTType] = [.midi] + ["mid", "midi", "musicxml", "mxl", "xml"].compactMap { UTType(filenameExtension: $0) } + [.xml]

    static func isSongFile(_ url: URL) -> Bool {
        ["mid", "midi", "musicxml", "mxl", "xml"].contains(url.pathExtension.lowercased())
    }

    /// Reads a song from a file; the title is the file name unless the score names itself.
    static func readSong(at url: URL, id: String, name: String) throws -> FallingSong {
        let kind = url.pathExtension.lowercased()
        if kind == "mid" || kind == "midi" {
            return FallingSong(midi: try MIDIFile.readSong(Data(contentsOf: url)), id: id, title: name, detail: L("File MIDI"))
        }
        let data = kind == "mxl" ? try unpack(url) : try Data(contentsOf: url)
        let score = try MusicXML.read(data, id: id, fallbackTitle: name)
        return FallingSong(score: score, title: score.title, detail: L("File MusicXML"))
    }

    static func loadSongFiles(from folder: URL) -> [FallingSong] {
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.creationDateKey])) ?? []
        return files.filter(isSongFile)
            .sorted { (try? $0.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? .distantPast
                > (try? $1.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? .distantPast }
            .compactMap { url in
                let name = url.deletingPathExtension().lastPathComponent
                return try? readSong(at: url, id: songFilePrefix + url.lastPathComponent, name: name)
            }
    }

    /// Asks for files to open.
    func chooseSongFiles() -> [FallingSong] {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = Self.songFileTypes
        panel.allowsMultipleSelection = true
        panel.message = L("Chọn file MIDI (.mid) hoặc MusicXML (.musicxml, .mxl) để chơi Nốt rơi.")
        guard panel.runModal() == .OK else { return [] }
        return openSongFiles(panel.urls)
    }

    /// Keeps a copy of each file and adds it to the shelf. Returns the songs that could be read.
    @discardableResult
    func openSongFiles(_ urls: [URL]) -> [FallingSong] {
        var opened: [FallingSong] = []
        for url in urls where Self.isSongFile(url) {
            attempt(L("Không mở được \(url.lastPathComponent)")) {
                let name = url.deletingPathExtension().lastPathComponent
                let kind = url.pathExtension.lowercased()
                // Check the file first, so a broken one is not kept.
                _ = try Self.readSong(at: url, id: "check", name: name)
                try FileManager.default.createDirectory(at: songsFolder, withIntermediateDirectories: true)
                var target = songsFolder.appending(path: "\(name).\(kind)")
                var number = 2
                while FileManager.default.fileExists(atPath: target.path) {
                    target = songsFolder.appending(path: "\(name) \(number).\(kind)")
                    number += 1
                }
                try FileManager.default.copyItem(at: url, to: target)
                let song = try Self.readSong(at: target, id: Self.songFilePrefix + target.lastPathComponent,
                                             name: target.deletingPathExtension().lastPathComponent)
                songFiles.insert(song, at: 0)
                opened.append(song)
            }
        }
        return opened
    }

    func removeSongFile(_ song: FallingSong) {
        guard song.id.hasPrefix(Self.songFilePrefix) else { return }
        try? FileManager.default.removeItem(at: songsFolder.appending(path: String(song.id.dropFirst(Self.songFilePrefix.count))))
        songFiles.removeAll { $0.id == song.id }
    }
}
