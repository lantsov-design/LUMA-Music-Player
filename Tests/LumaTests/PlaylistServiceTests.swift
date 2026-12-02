import XCTest
@testable import Luma

@MainActor
final class PlaylistServiceTests: XCTestCase {
    func testPlaylistsStartEmptyAndPersistCreatedItems() {
        let suiteName = "LumaTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let service = PlaylistService(defaults: defaults)
        XCTAssertTrue(service.playlists.isEmpty)

        service.create(name: "  Evening  ")

        XCTAssertEqual(service.playlists.map(\.name), ["Evening"])
        XCTAssertEqual(PlaylistService(defaults: defaults).playlists.map(\.name), ["Evening"])
    }

    func testEmptyPlaylistNameIsIgnored() {
        let suiteName = "LumaTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let service = PlaylistService(defaults: defaults)
        service.create(name: " \n ")

        XCTAssertTrue(service.playlists.isEmpty)
    }
}
