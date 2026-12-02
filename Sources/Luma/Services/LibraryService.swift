import Foundation
import AVFoundation
import AppKit
import UniformTypeIdentifiers

@MainActor
final class LibraryService: ObservableObject {
    @Published private(set) var tracks: [Track] = []
    @Published private(set) var isScanning = false
    @Published var errorMessage: String?
    @Published private(set) var selectedFolderNames: [String] = []

    private let bookmarksKey = "Luma.folderBookmarks"
    private let supportedExtensions: Set<String> = [
        "mp3", "m4a", "aac", "wav", "aif", "aiff", "flac", "alac"
    ]

    init() {
        restoreAndScan()
    }

    func chooseFolders() {
        chooseMusic(allowFolders: true, allowFiles: false)
    }

    func chooseFiles() {
        chooseMusic(allowFolders: false, allowFiles: true)
    }

    func addURL(_ url: URL) {
        guard supportedExtensions.contains(url.pathExtension.lowercased()) || url.hasDirectoryPath else {
            errorMessage = "Этот тип файла не поддерживается."
            return
        }
        var bookmarks = loadBookmarks()
        do {
            bookmarks[url.path] = try createBookmark(for: url)
            saveBookmarks(bookmarks)
            rescan()
        } catch {
            errorMessage = "Не удалось получить доступ к \(url.lastPathComponent): \(error.localizedDescription)"
        }
    }

    func toggleFavorite(_ track: Track) {
        guard let index = tracks.firstIndex(where: { $0.id == track.id }) else { return }
        tracks[index].isFavorite.toggle()
        var favorites = UserDefaults.standard.stringArray(forKey: "Luma.favoritePaths") ?? []
        if let path = track.url?.path {
            if tracks[index].isFavorite {
                if !favorites.contains(path) { favorites.append(path) }
            } else {
                favorites.removeAll { $0 == path }
            }
            UserDefaults.standard.set(favorites, forKey: "Luma.favoritePaths")
        }
    }

    func remove(_ track: Track) {
        tracks.removeAll { $0.id == track.id }
    }

    private func chooseMusic(allowFolders: Bool, allowFiles: Bool) {
        let panel = NSOpenPanel()
        panel.canChooseFiles = allowFiles
        panel.canChooseDirectories = allowFolders
        panel.allowsMultipleSelection = true
        panel.allowedContentTypes = allowFiles
            ? [.audio]
            : []
        panel.message = "Выберите папки или аудиофайлы для медиатеки Luma"

        guard panel.runModal() == .OK else { return }

        var bookmarks = loadBookmarks()
        for url in panel.urls {
            do {
                bookmarks[url.path] = try createBookmark(for: url)
            } catch {
                errorMessage = "Не удалось сохранить доступ к \(url.lastPathComponent): \(error.localizedDescription)"
                return
            }
        }
        saveBookmarks(bookmarks)
        rescan()
    }

    func rescan() {
        guard !isScanning else { return }
        isScanning = true
        let supportedExtensions = self.supportedExtensions
        let requiresSecurityScope = usesSecurityScopedBookmarks

        Task.detached(priority: .userInitiated) { [weak self] in
            guard let self else { return }
            let urls = await self.urlsFromBookmarks()
            var discovered: [Track] = []
            var folderNames: [String] = []
            var inaccessiblePaths: [String] = []
            let favoritePaths = Set(UserDefaults.standard.stringArray(forKey: "Luma.favoritePaths") ?? [])

            for root in urls {
                let didStartAccess = root.startAccessingSecurityScopedResource()
                if requiresSecurityScope && !didStartAccess {
                    inaccessiblePaths.append(root.path)
                    continue
                }
                defer {
                    if didStartAccess {
                        root.stopAccessingSecurityScopedResource()
                    }
                }

                if root.hasDirectoryPath {
                    folderNames.append(root.lastPathComponent)
                }

                if root.hasDirectoryPath,
                   let enumerator = FileManager.default.enumerator(
                    at: root,
                    includingPropertiesForKeys: [.isRegularFileKey],
                    options: [.skipsHiddenFiles, .skipsPackageDescendants]
                ) {
                    while let element = enumerator.nextObject() {
                        guard let fileURL = element as? URL,
                              supportedExtensions.contains(fileURL.pathExtension.lowercased()) else {
                            continue
                        }
                        var track = await self.makeTrack(from: fileURL)
                        track.isFavorite = favoritePaths.contains(fileURL.path)
                        discovered.append(track)
                    }
                } else if supportedExtensions.contains(root.pathExtension.lowercased()) {
                    var track = await self.makeTrack(from: root)
                    track.isFavorite = favoritePaths.contains(root.path)
                    discovered.append(track)
                }
            }

            await MainActor.run {
                let uniqueTracks = Dictionary(grouping: discovered, by: \.id).compactMap(\.value.first)
                self.tracks = uniqueTracks.sorted { left, right in
                    let albumComparison = left.album.localizedCaseInsensitiveCompare(right.album)
                    if albumComparison != .orderedSame {
                        return albumComparison == .orderedAscending
                    }
                    return left.title.localizedCaseInsensitiveCompare(right.title) == .orderedAscending
                }
                self.selectedFolderNames = folderNames
                if !inaccessiblePaths.isEmpty {
                    self.errorMessage = "Luma не может получить доступ к: \(inaccessiblePaths.joined(separator: ", ")). Добавьте папку повторно."
                }
                self.isScanning = false
            }
        }
    }

    private func restoreAndScan() {
        rescan()
    }

    private func urlsFromBookmarks() -> [URL] {
        var bookmarks = loadBookmarks()
        var resolvedURLs: [URL] = []
        var changed = false

        for (path, data) in bookmarks {
            var isStale = false
            do {
                let url = try URL(
                    resolvingBookmarkData: data,
                    options: bookmarkResolutionOptions,
                    relativeTo: nil,
                    bookmarkDataIsStale: &isStale
                )
                resolvedURLs.append(url)
                if isStale {
                    bookmarks[path] = try createBookmark(for: url)
                    changed = true
                }
            } catch {
                errorMessage = "Не удалось восстановить доступ к \(URL(fileURLWithPath: path).lastPathComponent): \(error.localizedDescription)"
            }
        }

        if changed { saveBookmarks(bookmarks) }
        return resolvedURLs
    }

    private func makeTrack(from url: URL) async -> Track {
        let asset = AVURLAsset(url: url)
        let metadata = try? await asset.load(.commonMetadata)
        let filename = url.deletingPathExtension().lastPathComponent
        var title = filename
        let parentName = url.deletingLastPathComponent().lastPathComponent
        var artist = parentName.isEmpty ? "Неизвестный исполнитель" : parentName
        var album = parentName.isEmpty ? "Без альбома" : parentName

        if let metadata {
            let titleTag = try? await metadataItem(metadata, identifier: .commonIdentifierTitle)
            let artistTag = try? await metadataItem(metadata, identifier: .commonIdentifierArtist)
            if let value = try? await metadataItem(metadata, identifier: .commonIdentifierAlbumName),
               !value.isEmpty {
                album = value
            }
            if let titleTag, !titleTag.isEmpty {
                title = titleTag
            }
            if let filenameParts = filename.components(separatedBy: " - ").withAtLeastTwoParts {
                if titleTag?.isEmpty != false {
                    title = filenameParts.dropFirst().joined(separator: " - ")
                }
                if artistTag?.isEmpty != false {
                    artist = filenameParts[0]
                }
            }
            if let artistTag, !artistTag.isEmpty {
                artist = artistTag
            }
        } else if let filenameParts = filename.components(separatedBy: " - ").withAtLeastTwoParts {
            artist = filenameParts[0]
            title = filenameParts.dropFirst().joined(separator: " - ")
        }

        let duration = (try? await asset.load(.duration).seconds) ?? 0
        var artwork: Data?
        if let metadata {
            for item in metadata where item.commonKey == .commonKeyArtwork {
                artwork = try? await item.load(.dataValue)
                if artwork != nil { break }
            }
        }
        return Track(
            id: Track.stableFileID(for: url.standardizedFileURL.path),
            title: title,
            artist: artist,
            album: album,
            duration: max(0, duration),
            url: url,
            artwork: artwork
        )
    }

    private func metadataItem(
        _ metadata: [AVMetadataItem],
        identifier: AVMetadataIdentifier
    ) async throws -> String? {
        let commonKey: AVMetadataKey?
        switch identifier {
        case .commonIdentifierTitle: commonKey = .commonKeyTitle
        case .commonIdentifierArtist: commonKey = .commonKeyArtist
        case .commonIdentifierAlbumName: commonKey = .commonKeyAlbumName
        default: commonKey = nil
        }
        for item in metadata where item.identifier == identifier || (commonKey != nil && item.commonKey == commonKey) {
            return try await item.load(.stringValue)
        }
        return nil
    }

    private var usesSecurityScopedBookmarks: Bool {
        ProcessInfo.processInfo.environment["APP_SANDBOX_CONTAINER_ID"] != nil
    }

    private var bookmarkCreationOptions: URL.BookmarkCreationOptions {
        usesSecurityScopedBookmarks ? [.withSecurityScope] : []
    }

    private var bookmarkResolutionOptions: URL.BookmarkResolutionOptions {
        usesSecurityScopedBookmarks ? [.withSecurityScope] : []
    }

    private func createBookmark(for url: URL) throws -> Data {
        try url.bookmarkData(
            options: bookmarkCreationOptions,
            includingResourceValuesForKeys: nil,
            relativeTo: nil
        )
    }

    private func loadBookmarks() -> [String: Data] {
        guard let data = UserDefaults.standard.data(forKey: bookmarksKey),
              let bookmarks = try? JSONDecoder().decode([String: Data].self, from: data) else {
            return [:]
        }
        return bookmarks
    }

    private func saveBookmarks(_ bookmarks: [String: Data]) {
        if let data = try? JSONEncoder().encode(bookmarks) {
            UserDefaults.standard.set(data, forKey: bookmarksKey)
        }
    }

}

private extension Array where Element == String {
    var withAtLeastTwoParts: [String]? {
        count >= 2 && !self[0].isEmpty && !dropFirst().allSatisfy(\.isEmpty) ? self : nil
    }
}
