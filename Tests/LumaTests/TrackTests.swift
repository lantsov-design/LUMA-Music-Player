import XCTest
@testable import Luma

final class TrackTests: XCTestCase {
    func testDurationFormatting() {
        XCTAssertEqual(formatDuration(244), "4:04")
        XCTAssertEqual(formatDuration(0), "—")
    }

    func testTrackIdentity() {
        let first = Track(title: "One", artist: "Artist", album: "Album")
        let second = Track(title: "One", artist: "Artist", album: "Album")
        XCTAssertNotEqual(first.id, second.id)
    }

    func testStableFileIdentitySurvivesRescan() {
        let first = Track.stableFileID(for: "/Music/Album/Track.flac")
        let second = Track.stableFileID(for: "/Music/Album/Track.flac")
        let otherFile = Track.stableFileID(for: "/Music/Album/Other.flac")

        XCTAssertEqual(first, second)
        XCTAssertNotEqual(first, otherFile)
    }
}
