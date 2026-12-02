import SwiftUI

struct PlayerBarView: View {
    @EnvironmentObject private var playback: PlaybackService
    @EnvironmentObject private var library: LibraryService
    @EnvironmentObject private var playlists: PlaylistService
    @Binding var showingQueue: Bool
    let openNowPlaying: () -> Void
    let openMiniPlayer: () -> Void

    var body: some View {
        HStack(spacing: 20) {
            HStack(spacing: 12) {
                if let track = playback.currentTrack {
                    CoverView(track: track, size: 48)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(track.title).font(.system(size: 13, weight: .semibold)).lineLimit(1)
                        Text("\(track.artist) · \(track.album)")
                            .font(.system(size: 11))
                            .foregroundStyle(LumaTheme.secondary)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: 180, alignment: .leading)
                    FavoriteButton(track: track)
                } else {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(LumaTheme.panelStrong)
                        .frame(width: 48, height: 48)
                        .overlay(Image(systemName: "music.note").foregroundStyle(LumaTheme.muted))
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Музыка ещё не выбрана").font(.system(size: 13, weight: .medium))
                        Text("Добавьте свою медиатеку").font(.system(size: 11)).foregroundStyle(LumaTheme.secondary)
                    }
                    .frame(maxWidth: 180, alignment: .leading)
                }
            }
            .frame(width: 290, alignment: .leading)

            VStack(spacing: 5) {
                HStack(spacing: 22) {
                    Button { playback.toggleShuffle() } label: { Image(systemName: "shuffle") }
                        .foregroundStyle(playback.isShuffling ? LumaTheme.accent : LumaTheme.secondary)
                        .help(playback.isShuffling ? "Выключить перемешивание" : "Включить перемешивание")
                    Button { playback.previous() } label: { Image(systemName: "backward.end.fill") }
                    Button { playback.togglePlayback() } label: {
                        Image(systemName: playback.isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(Color(hex: 0x182016))
                            .frame(width: 42, height: 42)
                            .background(Circle().fill(LumaTheme.accent))
                    }
                    .disabled(playback.currentTrack == nil)
                    .opacity(playback.currentTrack == nil ? 0.48 : 1)
                    Button { playback.next() } label: { Image(systemName: "forward.end.fill") }
                    Button {} label: { Image(systemName: "repeat") }
                        .foregroundStyle(LumaTheme.secondary)
                }
                .buttonStyle(.plain)
                .font(.system(size: 15))

                HStack(spacing: 8) {
                    Text(formatDuration(playback.elapsed))
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(LumaTheme.secondary)
                        .frame(width: 34, alignment: .trailing)
                    Slider(
                        value: Binding(
                            get: { playback.elapsed },
                            set: { playback.seek(to: $0) }
                        ),
                        in: 0...max(playback.currentTrack?.duration ?? 0, 1)
                    )
                    .controlSize(.mini)
                    .tint(LumaTheme.accent)
                    .disabled(playback.currentTrack == nil)
                    Text(formatDuration(playback.currentTrack?.duration ?? 0))
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(LumaTheme.secondary)
                        .frame(width: 34, alignment: .leading)
                }
                .frame(maxWidth: 440)
            }
            .frame(maxWidth: .infinity)

            HStack(spacing: 14) {
                Image(systemName: "speaker.wave.2")
                    .foregroundStyle(LumaTheme.secondary)
                Slider(value: Binding(
                    get: { playback.volume },
                    set: { playback.setVolume($0) }
                ), in: 0...1)
                .frame(width: 80)
                .tint(LumaTheme.accent)
                Button {
                    showingQueue.toggle()
                } label: {
                    Image(systemName: "list.bullet")
                        .foregroundStyle(showingQueue ? LumaTheme.accentBright : LumaTheme.secondary)
                }
                .help("Очередь воспроизведения")
                Button(action: openNowPlaying) {
                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                        .foregroundStyle(LumaTheme.secondary)
                }
                .help("Сейчас играет")
                Button(action: openMiniPlayer) {
                    Image(systemName: "rectangle.compress.vertical")
                        .foregroundStyle(LumaTheme.secondary)
                }
                .help("Мини-плеер")
            }
            .buttonStyle(.plain)
            .frame(width: 250, alignment: .trailing)
        }
        .padding(.horizontal, 22)
        .background(Color(hex: 0x1C2030).opacity(0.94))
        .overlay(alignment: .top) {
            Rectangle().fill(.white.opacity(0.12)).frame(height: 1)
        }
    }
}

struct QueueView: View {
    @EnvironmentObject private var playback: PlaybackService
    @EnvironmentObject private var library: LibraryService
    @EnvironmentObject private var playlists: PlaylistService
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Очередь").font(.system(size: 18, weight: .bold))
                Spacer()
                Text("\(playback.queue.count)").font(.system(size: 12)).foregroundStyle(LumaTheme.secondary)
                Button { playback.clear() } label: {
                    Image(systemName: "xmark.circle")
                }
                .buttonStyle(.plain)
                .disabled(playback.queue.isEmpty)
            }
            .padding(.top, 18)

            if playback.queue.isEmpty {
                EmptyContentView(icon: "list.bullet", title: "Очередь пуста", detail: "Выберите трек, чтобы начать слушать.")
            } else {
                List {
                    ForEach(Array(playback.queue.enumerated()), id: \.element.id) { index, track in
                        TrackRow(track: track, index: index + 1)
                            .listRowBackground(Color.clear)
                    }
                    .onMove(perform: playback.moveQueue)
                    .onDelete(perform: playback.removeQueueItems)
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
        }
        .padding(.horizontal, 14)
        .background(Color(hex: 0x1C2030).opacity(0.3))
        .overlay(alignment: .leading) {
            Rectangle().fill(.white.opacity(0.08)).frame(width: 1)
        }
    }
}
