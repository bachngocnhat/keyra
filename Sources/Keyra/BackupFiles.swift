import AppKit
import KeyraCore
import UniformTypeIdentifiers

/// Backing up and restoring the data folder from Settings.
extension AppModel {
    /// Where a restore puts the data it replaces: next to the data folder, never inside it.
    var setAsideFolder: URL { dataFolder.deletingLastPathComponent().appending(path: "Keyra Backups", directoryHint: .isDirectory) }

    func exportBackup() {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = Backup.suggestedName()
        panel.allowedContentTypes = [UTType(filenameExtension: Backup.fileExtension) ?? .zip]
        panel.message = L("Lưu toàn bộ tiến độ, bản ghi, bản nhạc và bài hát đã mở vào một file.")
        guard panel.runModal() == .OK, let url = panel.url else { return }
        attempt(L("Không sao lưu được")) {
            try saveEverythingNow()
            try Backup.archive(dataFolder, to: url)
        }
    }

    func importBackup() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [UTType(filenameExtension: Backup.fileExtension) ?? .zip, .zip]
        panel.allowsMultipleSelection = false
        panel.message = L("Chọn file sao lưu của Keyra.")
        guard panel.runModal() == .OK, let url = panel.url else { return }
        attempt(L("Không khôi phục được")) {
            let unpacked = try Backup.unpack(url, into: FileManager.default.temporaryDirectory)
            let alert = NSAlert()
            alert.messageText = L("Thay dữ liệu hiện tại bằng bản sao lưu?")
            alert.informativeText = L("Dữ liệu đang có sẽ được cất sang thư mục “Keyra Backups”, nên bạn vẫn lấy lại được nếu cần.")
            alert.addButton(withTitle: L("Khôi phục"))
            alert.addButton(withTitle: L("Huỷ"))
            guard alert.runModal() == .alertFirstButtonReturn else {
                try? FileManager.default.removeItem(at: unpacked)
                return
            }
            try saveEverythingNow()
            try Backup.replace(dataFolder, with: unpacked, keepingOldIn: setAsideFolder)
            try reloadFromDisk()
        }
    }

    func revealDataFolder() {
        try? FileManager.default.createDirectory(at: dataFolder, withIntermediateDirectories: true)
        NSWorkspace.shared.activateFileViewerSelecting([dataFolder])
    }

    /// The version written into the app by `scripts/build-app.sh`, or "dev" when run from the package.
    static var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev"
    }
}
