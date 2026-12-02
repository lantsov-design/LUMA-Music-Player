import Foundation
import CryptoKit

struct Track: Identifiable, Hashable, Codable {
    let id: UUID
    var title: String
    var artist: String
    var album: String
    var duration: TimeInterval
    var url: URL?
    var isFavorite: Bool
    var playCount: Int
    var artwork: Data?

    static func stableFileID(for path: String) -> UUID {
        let digest = Array(SHA256.hash(data: Data(path.utf8)).prefix(16))
        return UUID(uuid: (
            digest[0], digest[1], digest[2], digest[3],
            digest[4], digest[5], digest[6], digest[7],
            digest[8], digest[9], digest[10], digest[11],
            digest[12], digest[13], digest[14], digest[15]
        ))
    }

    init(
        id: UUID = UUID(),
        title: String,
        artist: String,
        album: String,
        duration: TimeInterval = 180,
        url: URL? = nil,
        isFavorite: Bool = false,
        playCount: Int = 0,
        artwork: Data? = nil
    ) {
        self.id = id
        self.title = title
        self.artist = artist
        self.album = album
        self.duration = duration
        self.url = url
        self.isFavorite = isFavorite
        self.playCount = playCount
        self.artwork = artwork
    }
}
