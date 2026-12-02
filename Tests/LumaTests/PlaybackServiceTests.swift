import XCTest
@testable import Luma

@MainActor
final class PlaybackServiceTests: XCTestCase {
    func testSetQueueAndNextTrack() {
        let playback = PlaybackService()
        let tracks = [
            Track(title: "First", artist: "Artist", album: "Album"),
            Track(title: "Second", artist: "Artist", album: "Album")
        ]

        playback.setQueue(tracks)

        XCTAssertEqual(playback.queue.count, 2)
        XCTAssertEqual(playback.currentTrack?.title, "First")

        playback.next()
        XCTAssertEqual(playback.currentTrack?.title, "Second")
    }

    func testPreviousTrackWrapsToEnd() {
        let playback = PlaybackService()
        let tracks = [
            Track(title: "First", artist: "Artist", album: "Album"),
            Track(title: "Second", artist: "Artist", album: "Album")
        ]

        playback.setQueue(tracks)
        playback.previous()

        XCTAssertEqual(playback.currentTrack?.title, "Second")
    }

    func testPlaybackAdvancesThroughQueueAndStopsAtEnd() {
        let playback = PlaybackService()
        let tracks = [
            Track(title: "First", artist: "Artist", album: "Album"),
            Track(title: "Second", artist: "Artist", album: "Album"),
            Track(title: "Third", artist: "Artist", album: "Album")
        ]

        playback.play(tracks[0], from: tracks)
        playback.advanceAfterCurrentTrack()
        XCTAssertEqual(playback.currentTrack?.title, "Second")
        XCTAssertTrue(playback.isPlaying)

        playback.advanceAfterCurrentTrack()
        XCTAssertEqual(playback.currentTrack?.title, "Third")
        XCTAssertTrue(playback.isPlaying)

        playback.advanceAfterCurrentTrack()
        XCTAssertFalse(playback.isPlaying)
        XCTAssertEqual(playback.currentTrack?.title, "Third")
    }

    func testShuffleVisitsEveryQueuedTrackBeforeNaturalStop() throws {
        let playback = PlaybackService()
        let tracks = [
            Track(title: "First", artist: "Artist", album: "Album"),
            Track(title: "Second", artist: "Artist", album: "Album"),
            Track(title: "Third", artist: "Artist", album: "Album"),
            Track(title: "Fourth", artist: "Artist", album: "Album")
        ]
        playback.setQueue(tracks)
        playback.toggleShuffle()

        var playedIDs = [try XCTUnwrap(playback.currentTrack).id]
        for _ in 1..<tracks.count {
            playback.advanceAfterCurrentTrack()
            playedIDs.append(try XCTUnwrap(playback.currentTrack).id)
        }

        playback.advanceAfterCurrentTrack()

        XCTAssertTrue(playback.isShuffling)
        XCTAssertFalse(playback.isPlaying)
        XCTAssertEqual(Set(playedIDs), Set(tracks.map(\.id)))
    }

    func testVolumeIsClampedToSupportedRange() {
        let playback = PlaybackService()
        playback.setVolume(1.25)
        XCTAssertEqual(playback.volume, 1)

        playback.setVolume(-0.25)
        XCTAssertEqual(playback.volume, 0)
    }
}
