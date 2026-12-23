import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        if ProcessInfo.processInfo.environment["KEYRA_PLUGIN_CHECK"] != nil {
            NSApp.setActivationPolicy(.prohibited)
            NSApp.windows.forEach { $0.orderOut(nil) }
            let model = AppModel(dataDirectory: FileManager.default.temporaryDirectory.appending(path: "KeyraPluginCheck"))
            Task {
                await model.plugins.runCheck()
                exit(0)
            }
            return
        }
        if let folder = Snapshots.folder {
            // Stay out of the way: no Dock icon, and the normal window is hidden at once.
            NSApp.setActivationPolicy(.prohibited)
            NSApp.windows.forEach { $0.orderOut(nil) }
            Snapshots.run(into: folder)
            return
        }
        // Launched from a Swift package there is no app bundle, so ask for a normal Dock app,
        // with the cat as its icon (a built Keyra.app gets it from AppIcon.icns).
        NSApp.setActivationPolicy(.regular)
        if Bundle.main.object(forInfoDictionaryKey: "CFBundleIconFile") == nil {
            let renderer = ImageRenderer(content: AppIconView().frame(width: 512, height: 512))
            renderer.scale = 2
            if let icon = renderer.nsImage { NSApp.applicationIconImage = icon }
        }
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        Snapshots.folder == nil && ProcessInfo.processInfo.environment["KEYRA_PLUGIN_CHECK"] == nil
    }
}

@main
struct KeyraApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @State private var model = AppModel(dataDirectory: Snapshots.folder != nil
        ? FileManager.default.temporaryDirectory.appending(path: "KeyraSnapshotsMain")
        : URL.applicationSupportDirectory.appending(path: "Keyra"))
    /// The cat's welcome, once per launch; never in snapshots.
    @State private var showsLaunch = Snapshots.folder == nil

    var body: some Scene {
        WindowGroup("Keyra") {
            RootView()
                .environment(model)
                .frame(minWidth: 960, minHeight: 640)
                .onAppear { if Snapshots.folder == nil { model.start() } }
                .overlay {
                    if showsLaunch {
                        LaunchView { withAnimation(.easeInOut(duration: 0.4)) { showsLaunch = false } }
                            .transition(.opacity)
                    }
                }
        }
        Settings {
            SettingsView().environment(model)
        }
    }
}
