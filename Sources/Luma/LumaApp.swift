import SwiftUI
import AppKit

@main
struct LumaApp: App {
    @Environment(\.openWindow) private var openWindow
    @NSApplicationDelegateAdaptor(MenuBarController.self) private var menuBar
    @StateObject private var library = LibraryService()
    @StateObject private var playback = PlaybackService()
    @StateObject private var playlists = PlaylistService()
    @StateObject private var windowPresentation = WindowPresentationController()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(library)
                .environmentObject(playback)
                .environmentObject(playlists)
                .environmentObject(windowPresentation)
                .onAppear {
                    menuBar.attach(playback: playback)
                }
        }
        .defaultSize(width: WindowLayout.defaultWidth, height: WindowLayout.defaultHeight)
        .windowResizability(.contentMinSize)
        .windowStyle(.hiddenTitleBar)
        .commands {
            CommandGroup(replacing: .appInfo) {
                Button("Об Luma") {
                    openWindow(id: "about")
                }
            }
            CommandGroup(replacing: .newItem) {
                Button("Add Music Folder…") {
                    library.chooseFolders()
                }
                .keyboardShortcut("o", modifiers: .command)
            }
            CommandMenu("Library") {
                Button("Rescan Library") {
                    library.rescan()
                }
                .keyboardShortcut("r", modifiers: .command)
            }
            CommandMenu("Playback") {
                Button("Play / Pause") {
                    playback.togglePlayback()
                }
                .keyboardShortcut(.space, modifiers: [])
                Button("Next Track") {
                    playback.next()
                }
                .keyboardShortcut(.rightArrow, modifiers: .command)
            }
        }

        Window("О приложении Luma", id: "about") {
            AboutView()
        }
        .defaultSize(width: 460, height: 560)
        .windowResizability(.contentSize)

        Settings {
            SettingsView()
                .environmentObject(library)
                .environmentObject(playback)
                .environmentObject(playlists)
        }
    }
}
