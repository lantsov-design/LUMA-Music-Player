import Foundation

struct Playlist: Identifiable, Hashable, Codable {
    let id: UUID
    var name: String
    var trackIDs: [UUID]
    var modifiedAt: Date

    init(id: UUID = UUID(), name: String, trackIDs: [UUID] = [], modifiedAt: Date = .now) {
        self.id = id
        self.name = name
        self.trackIDs = trackIDs
        self.modifiedAt = modifiedAt
    }
}
