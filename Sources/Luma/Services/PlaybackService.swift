import Foundation
import AVFoundation
import Combine
import MediaPlayer
import SwiftUI

@MainActor
final class PlaybackService: NSObject, ObservableObject {
    @Published var queue: [Track] = []
    @Published var currentTrack: Track?
    @Published var isPlaying = false
    @Published var isShuffling = false
    @Published var elapsed: TimeInterval = 0
    @Published var volume: Double = 0.72
    @Published var errorMessage: String?

    private var player: AVAudioPlayer?
    private var activePlayerIdentifier: ObjectIdentifier?
    private var timer: Timer?
    private var shuffledQueue: [Track] = []
    private var activeURL: URL?
    private var activeURLHasScopedAccess = false

    override init() {
        super.init()
        configureRemoteCommands()
    }

    func play(_ track: Track) {
        if let url = track.url {
            let startedAccess = url.startAccessingSecurityScopedResource()
            do {
                let newPlayer = try AVAudioPlayer(contentsOf: url)
                stopActiveResource()
                activeURL = url
                activeURLHasScopedAccess = startedAccess
                player = newPlayer
                activePlayerIdentifier = ObjectIdentifier(newPlayer)
                newPlayer.delegate = self
                player?.volume = Float(volume)
                player?.prepareToPlay()
                guard player?.play() == true else {
                    player = nil
                    activePlayerIdentifier = nil
                    stopActiveResource()
                    if startedAccess {
                        url.stopAccessingSecurityScopedResource()
                    }
                    errorMessage = "Не удалось начать воспроизведение файла «\(url.lastPathComponent)»."
                    isPlaying = false
                    return
                }
                currentTrack = track
                isPlaying = true
                elapsed = 0
                if !queue.contains(where: { $0.id == track.id }) {
                    queue = [track]
                    resetShuffledQueue(startingWith: track)
                }
                startTimer()
                updateNowPlaying()
            } catch {
                if startedAccess {
                    url.stopAccessingSecurityScopedResource()
                }
                errorMessage = "Не удалось открыть «\(url.lastPathComponent)»: \(error.localizedDescription)"
            }
            return
        }

        player?.stop()
        player = nil
        activePlayerIdentifier = nil
        stopActiveResource()
        currentTrack = track
        isPlaying = true
        elapsed = 0
        if !queue.contains(where: { $0.id == track.id }) {
            queue = [track]
            resetShuffledQueue(startingWith: track)
        }
        startTimer()
        updateNowPlaying()
    }

    func play(_ track: Track, from tracks: [Track]) {
        queue = tracks
        resetShuffledQueue(startingWith: track)
        play(track)
    }

    func toggleShuffle() {
        isShuffling.toggle()
        if isShuffling {
            resetShuffledQueue(startingWith: currentTrack)
        } else {
            shuffledQueue = []
        }
    }

    func togglePlayback() {
        if isPlaying {
            pause()
        } else if let player {
            isPlaying = player.play()
            if isPlaying { startTimer() }
            updateNowPlaying()
        } else if let currentTrack {
            play(currentTrack)
        }
    }

    func pause() {
        player?.pause()
        isPlaying = false
        timer?.invalidate()
        updateNowPlaying()
    }

    func next() {
        let playbackQueue = activeQueue
        guard !playbackQueue.isEmpty else { return }
        let nextIndex: Int
        if let currentTrack, let index = playbackQueue.firstIndex(where: { $0.id == currentTrack.id }) {
            nextIndex = (index + 1) % playbackQueue.count
        } else {
            nextIndex = 0
        }
        play(playbackQueue[nextIndex])
    }

    func advanceAfterCurrentTrack() {
        if let currentTrack,
           let index = activeQueue.firstIndex(where: { $0.id == currentTrack.id }),
           activeQueue.indices.contains(index + 1) {
            play(activeQueue[index + 1])
            return
        }

        player = nil
        activePlayerIdentifier = nil
        stopActiveResource()
        isPlaying = false
        elapsed = currentTrack?.duration ?? elapsed
        timer?.invalidate()
        updateNowPlaying()
    }

    func previous() {
        let playbackQueue = activeQueue
        guard !playbackQueue.isEmpty else { return }
        let previousIndex: Int
        if let currentTrack, let index = playbackQueue.firstIndex(where: { $0.id == currentTrack.id }) {
            previousIndex = (index - 1 + playbackQueue.count) % playbackQueue.count
        } else {
            previousIndex = 0
        }
        play(playbackQueue[previousIndex])
    }

    func seek(to value: Double) {
        let duration = currentTrack?.duration ?? value
        elapsed = min(max(value, 0), duration)
        player?.currentTime = elapsed
        updateNowPlaying()
    }

    func setVolume(_ value: Double) {
        volume = min(max(value, 0), 1)
        player?.volume = Float(volume)
    }

    func setQueue(_ tracks: [Track], startAt index: Int = 0) {
        queue = tracks
        guard !tracks.isEmpty else {
            clear()
            return
        }
        let track = tracks[min(max(index, 0), tracks.count - 1)]
        resetShuffledQueue(startingWith: track)
        play(track)
    }

    func enqueue(_ track: Track) {
        guard !queue.contains(where: { $0.id == track.id }) else { return }
        queue.append(track)
        if isShuffling {
            if let currentTrack,
               let currentIndex = shuffledQueue.firstIndex(where: { $0.id == currentTrack.id }) {
                let insertionIndex = Int.random(in: (currentIndex + 1)...shuffledQueue.count)
                shuffledQueue.insert(track, at: insertionIndex)
            } else {
                resetShuffledQueue(startingWith: track)
            }
        }
        if currentTrack == nil {
            play(track)
        }
    }

    func moveQueue(from source: IndexSet, to destination: Int) {
        let movingItems = source.map { queue[$0] }
        queue.remove(atOffsets: source)
        let insertionIndex = min(destination, queue.count)
        queue.insert(contentsOf: movingItems, at: insertionIndex)
    }

    func removeQueueItems(at offsets: IndexSet) {
        let removedIDs = Set(offsets.compactMap { queue.indices.contains($0) ? queue[$0].id : nil })
        let removedCurrentTrack = offsets.contains { queue.indices.contains($0) && queue[$0].id == currentTrack?.id }
        queue.remove(atOffsets: offsets)
        if isShuffling {
            shuffledQueue.removeAll { removedIDs.contains($0.id) }
        }
        if removedCurrentTrack {
            if let nextTrack = activeQueue.first {
                resetShuffledQueue(startingWith: nextTrack)
                play(nextTrack)
            } else {
                clear()
            }
        }
    }

    func clear() {
        player?.stop()
        player = nil
        activePlayerIdentifier = nil
        stopActiveResource()
        currentTrack = nil
        isPlaying = false
        elapsed = 0
        queue = []
        shuffledQueue = []
        timer?.invalidate()
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
    }

    private var activeQueue: [Track] {
        isShuffling ? shuffledQueue : queue
    }

    private func resetShuffledQueue(startingWith track: Track?) {
        guard isShuffling else { return }
        let remainingTracks = queue.filter { $0.id != track?.id }.shuffled()
        if let track, queue.contains(where: { $0.id == track.id }) {
            shuffledQueue = [track] + remainingTracks
        } else {
            shuffledQueue = queue.shuffled()
        }
    }

    private func startTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                if let player = self.player {
                    self.elapsed = player.currentTime
                }
            }
        }
    }

    private func stopActiveResource() {
        if activeURLHasScopedAccess {
            activeURL?.stopAccessingSecurityScopedResource()
        }
        activeURL = nil
        activeURLHasScopedAccess = false
    }

    private func configureRemoteCommands() {
        let center = MPRemoteCommandCenter.shared()
        center.playCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.togglePlayback() }
            return .success
        }
        center.pauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.pause() }
            return .success
        }
        center.nextTrackCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.next() }
            return .success
        }
        center.previousTrackCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.previous() }
            return .success
        }
    }

    private func updateNowPlaying() {
        guard let track = currentTrack else { return }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = [
            MPMediaItemPropertyTitle: track.title,
            MPMediaItemPropertyArtist: track.artist,
            MPMediaItemPropertyAlbumTitle: track.album,
            MPMediaItemPropertyPlaybackDuration: track.duration,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: elapsed,
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0
        ]
    }
}

extension PlaybackService: AVAudioPlayerDelegate {
    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        let finishedPlayerIdentifier = ObjectIdentifier(player)
        Task { @MainActor [weak self] in
            guard let self, self.activePlayerIdentifier == finishedPlayerIdentifier else { return }
            if flag {
                self.advanceAfterCurrentTrack()
            } else {
                self.player = nil
                self.activePlayerIdentifier = nil
                self.stopActiveResource()
                self.isPlaying = false
                self.timer?.invalidate()
                self.errorMessage = "Не удалось завершить воспроизведение трека."
                self.updateNowPlaying()
            }
        }
    }
}
