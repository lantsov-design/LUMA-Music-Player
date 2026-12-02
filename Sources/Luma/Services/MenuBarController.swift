import AppKit
import Combine
import SwiftUI

@MainActor
final class MenuBarController: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private var playback: PlaybackService?
    private var playbackObservation: AnyCancellable?

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem?.button?.image = NSImage(systemSymbolName: "waveform", accessibilityDescription: "Luma")
        statusItem?.button?.toolTip = "Luma"

        rebuildMenu()
    }

    func attach(playback: PlaybackService) {
        self.playback = playback
        playbackObservation = Publishers.CombineLatest(playback.$currentTrack, playback.$isPlaying)
            .dropFirst()
            .sink { [weak self] _, _ in
                Task { @MainActor [weak self] in
                    self?.rebuildMenu()
                }
            }
        rebuildMenu()
    }

    private func rebuildMenu() {
        let menu = NSMenu()
        let trackTitle = playback?.currentTrack?.title ?? "Ничего не играет"
        menu.addItem(NSMenuItem(title: trackTitle, action: nil, keyEquivalent: ""))
        menu.addItem(.separator())

        menu.addItem(controlItem(
            title: "Предыдущий трек",
            symbol: "backward.end.fill",
            action: #selector(previousTrack)
        ))
        menu.addItem(controlItem(
            title: playback?.isPlaying == true ? "Пауза" : "Воспроизвести",
            symbol: playback?.isPlaying == true ? "pause.fill" : "play.fill",
            action: #selector(togglePlayback)
        ))
        menu.addItem(controlItem(
            title: "Следующий трек",
            symbol: "forward.end.fill",
            action: #selector(nextTrack)
        ))

        menu.addItem(.separator())
        let quitItem = NSMenuItem(title: "Завершить Luma", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.addItem(quitItem)
        statusItem?.menu = menu
    }

    private func controlItem(title: String, symbol: String, action: Selector) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        if let image = NSImage(systemSymbolName: symbol, accessibilityDescription: title) {
            image.isTemplate = true
            image.size = NSSize(width: 16, height: 16)
            item.image = image
        }
        return item
    }

    @objc private func previousTrack() {
        playback?.previous()
        rebuildMenu()
    }

    @objc private func togglePlayback() {
        playback?.togglePlayback()
        rebuildMenu()
    }

    @objc private func nextTrack() {
        playback?.next()
        rebuildMenu()
    }
}
