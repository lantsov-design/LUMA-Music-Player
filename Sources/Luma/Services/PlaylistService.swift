import Foundation
import Combine

@MainActor
final class PlaylistService: ObservableObject {
    @Published private(set) var playlists: [Playlist]
    @Published var errorMessage: String?

    private let storageKey = "Luma.playlists"
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: storageKey),
           let saved = try? JSONDecoder().decode([Playlist].self, from: data) {
            playlists = saved
        } else {
            playlists = []
        }
    }

    func create(name: String) {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return }
        playlists.append(Playlist(name: trimmedName))
        persist()
    }

    func rename(_ playlist: Playlist, to name: String) {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty,
              let index = playlists.firstIndex(where: { $0.id == playlist.id }) else { return }
        playlists[index].name = trimmedName
        playlists[index].modifiedAt = .now
        persist()
    }

    func delete(_ playlist: Playlist) {
        playlists.removeAll { $0.id == playlist.id }
        persist()
    }

    func add(_ track: Track, to playlist: Playlist) {
        guard let index = playlists.firstIndex(where: { $0.id == playlist.id }),
              !playlists[index].trackIDs.contains(track.id) else { return }
        playlists[index].trackIDs.append(track.id)
        playlists[index].modifiedAt = .now
        persist()
    }

    func tracks(in playlist: Playlist, from library: [Track]) -> [Track] {
        let lookup = Dictionary(uniqueKeysWithValues: library.map { ($0.id, $0) })
        return playlist.trackIDs.compactMap { lookup[$0] }
    }

    private func persist() {
        do {
            let data = try JSONEncoder().encode(playlists)
            defaults.set(data, forKey: storageKey)
        } catch {
            errorMessage = "Не удалось сохранить плейлист: \(error.localizedDescription)"
        }
    }
}
