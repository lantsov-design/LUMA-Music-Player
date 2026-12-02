import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject private var library: LibraryService
    @State private var isDropTargeted = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                Text("ДОБРО ПОЖАЛОВАТЬ В LUMA")
                    .font(.system(size: 12, weight: .semibold))
                    .tracking(0.6)
                    .foregroundStyle(LumaTheme.secondary)
                    .padding(.top, 28)

                VStack(spacing: 20) {
                    Image(systemName: "folder")
                        .font(.system(size: 44, weight: .regular))
                        .foregroundStyle(LumaTheme.accentBright)
                    Text("Ваша музыка начинается здесь")
                        .font(.system(size: 30, weight: .bold))
                        .multilineTextAlignment(.center)
                    Text("Перетащите папку с музыкой сюда или выберите её на Mac.")
                        .font(.system(size: 16))
                        .foregroundStyle(LumaTheme.secondary)
                        .multilineTextAlignment(.center)
                    HStack(spacing: 16) {
                        Button(action: library.chooseFolders) {
                            Label("Выбрать папку", systemImage: "folder")
                                .frame(width: 220, height: 44)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(LumaTheme.accent)
                        .foregroundStyle(Color(hex: 0x182016))

                        Button(action: library.chooseFiles) {
                            Label("Выбрать файлы", systemImage: "music.note")
                                .frame(width: 190, height: 44)
                        }
                        .buttonStyle(.bordered)
                    }
                    Text("FLAC · ALAC · WAV · AIFF · MP3 · AAC")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(LumaTheme.secondary)
                    Label("Только на вашем Mac. Без аккаунта и загрузки в облако.", systemImage: "checkmark")
                        .font(.system(size: 12))
                        .foregroundStyle(LumaTheme.success)
                }
                .frame(maxWidth: .infinity, minHeight: 420)
                .padding(28)
                .background {
                    RoundedRectangle(cornerRadius: 24)
                        .fill(LumaTheme.panel.opacity(0.55))
                        .overlay {
                            RoundedRectangle(cornerRadius: 24)
                                .strokeBorder(
                                    LumaTheme.accentBright.opacity(isDropTargeted ? 0.9 : 0.36),
                                    style: StrokeStyle(lineWidth: 1, dash: [8, 8])
                                )
                        }
                }
                .onDrop(of: [.fileURL], isTargeted: $isDropTargeted) { providers in
                    for provider in providers {
                        _ = provider.loadObject(ofClass: URL.self) { url, _ in
                            guard let url else { return }
                            DispatchQueue.main.async {
                                library.addURL(url)
                            }
                        }
                    }
                    return !providers.isEmpty
                }

                HStack(alignment: .top, spacing: 36) {
                    onboardingStep("01", title: "Выберите музыку", detail: "Папка или отдельные аудиофайлы")
                    onboardingStep("02", title: "Соберите коллекцию", detail: "Обложки и теги появятся автоматически")
                }
                .padding(.bottom, 28)
            }
            .padding(.horizontal, 32)
        }
        .overlay {
            if library.isScanning {
                VStack {
                    ProgressView()
                    Text("Добавляю музыку…")
                        .font(.system(size: 13))
                        .foregroundStyle(LumaTheme.secondary)
                }
                .padding(18)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
            }
        }
    }

    private func onboardingStep(_ number: String, title: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(number).font(.system(size: 22, weight: .bold)).foregroundStyle(LumaTheme.accentBright)
            Text(title).font(.system(size: 19, weight: .semibold))
            Text(detail).font(.system(size: 13)).foregroundStyle(LumaTheme.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct HomeView: View {
    @EnvironmentObject private var library: LibraryService
    @EnvironmentObject private var playback: PlaybackService
    @EnvironmentObject private var playlists: PlaylistService
    let openAlbum: (String) -> Void
    let openPlaylist: (UUID) -> Void

    private var albums: [AlbumSummary] { AlbumSummary.group(library.tracks).prefix(6).map { $0 } }
    private var recentTracks: [Track] { Array(library.tracks.suffix(8).reversed()) }
    private var featuredPlaylist: Playlist? { playlists.playlists.first }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Хороший вечер начинается здесь")
                        .font(.system(size: 30, weight: .bold))
                    Text("Ваша музыка, в вашем ритме.")
                        .font(.system(size: 16))
                        .foregroundStyle(LumaTheme.secondary)
                }
                .padding(.top, 28)

                HStack {
                    VStack(alignment: .leading, spacing: 13) {
                        Text("СОБРАНО ВАМИ  /  \(library.tracks.count) ТРЕКОВ")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(LumaTheme.secondary)
                        Text(featuredPlaylist?.name ?? "Ваша коллекция")
                            .font(.system(size: 40, weight: .bold))
                        Text(featuredPlaylist == nil
                             ? "Вся музыка хранится на вашем Mac."
                             : "Сохранённая музыка, в вашем настроении.")
                            .font(.system(size: 16))
                            .foregroundStyle(LumaTheme.secondary)
                        HStack(spacing: 12) {
                            Button {
                                playback.setQueue(library.tracks)
                            } label: {
                                Label("Слушать", systemImage: "play.fill")
                                    .frame(width: 220, height: 42)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(LumaTheme.accent)
                            .foregroundStyle(Color(hex: 0x182016))

                            if let featuredPlaylist {
                                Button {
                                    openPlaylist(featuredPlaylist.id)
                                } label: {
                                    Label("Открыть плейлист", systemImage: "text.line.first.and.arrowtriangle.forward")
                                        .frame(height: 42)
                                        .padding(.horizontal, 16)
                                }
                                .buttonStyle(.bordered)
                            }
                        }
                        .padding(.top, 16)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "waveform")
                        .font(.system(size: 74, weight: .ultraLight))
                        .foregroundStyle(LumaTheme.accentBright.opacity(0.6))
                        .padding(.trailing, 30)
                }
                .padding(28)
                .frame(maxWidth: .infinity, minHeight: 260, alignment: .leading)
                .background(
                    LinearGradient(
                        colors: [LumaTheme.accentBright.opacity(0.20), LumaTheme.panel.opacity(0.75), LumaTheme.success.opacity(0.10)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    in: RoundedRectangle(cornerRadius: 24)
                )
                .overlay(RoundedRectangle(cornerRadius: 24).stroke(.white.opacity(0.12), lineWidth: 1))

                if !albums.isEmpty {
                    VStack(alignment: .leading, spacing: 14) {
                        SectionHeading(title: "Недавно добавлено", subtitle: nil)
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 20)], alignment: .leading, spacing: 18) {
                            ForEach(albums) { album in
                                AlbumCard(album: album) { openAlbum(album.title) }
                            }
                        }
                    }
                }

                if !recentTracks.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        SectionHeading(title: "Недавно слушали", subtitle: nil)
                        ForEach(Array(recentTracks.enumerated()), id: \.element.id) { index, track in
                            TrackRow(track: track, index: index + 1, playQueue: recentTracks)
                        }
                    }
                }
            }
            .padding(.horizontal, 32)
            .padding(.bottom, 26)
        }
    }
}

struct LibraryView: View {
    @EnvironmentObject private var library: LibraryService
    @State private var selectedTab = "Альбомы"
    let openAlbum: (String) -> Void
    let openArtist: (String) -> Void
    let openPlaylist: (UUID) -> Void

    private let tabs = ["Альбомы", "Треки", "Исполнители", "Плейлисты"]

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Медиатека").font(.system(size: 30, weight: .bold))
                Text("\(library.tracks.count.formatted()) треков · \(AlbumSummary.group(library.tracks).count) альбомов · \(Set(library.tracks.map(\.artist)).count) исполнителей")
                    .font(.system(size: 16))
                    .foregroundStyle(LumaTheme.secondary)
            }
            .padding(.top, 24)

            SegmentPicker(options: tabs, selection: $selectedTab)
            if library.tracks.isEmpty {
                EmptyContentView(
                    icon: "music.note.list",
                    title: "Медиатека пока пуста",
                    detail: "Добавьте папку с музыкой, чтобы начать."
                )
            } else {
                ScrollView {
                    switch selectedTab {
                    case "Треки":
                        VStack(spacing: 4) {
                            ForEach(Array(library.tracks.enumerated()), id: \.element.id) { index, track in
                                TrackRow(track: track, index: index + 1)
                            }
                        }
                    case "Исполнители":
                        ArtistGrid(artists: Array(Set(library.tracks.map(\.artist))).sorted(), openArtist: openArtist)
                    case "Плейлисты":
                        PlaylistGrid(openPlaylist: openPlaylist)
                    default:
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 180), spacing: 20)], alignment: .leading, spacing: 20) {
                            ForEach(AlbumSummary.group(library.tracks)) { album in
                                AlbumCard(album: album) { openAlbum(album.title) }
                            }
                        }
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 32)
    }
}

struct PlaylistsView: View {
    @EnvironmentObject private var playlists: PlaylistService
    let openPlaylist: (UUID) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Плейлисты").font(.system(size: 30, weight: .bold))
                Text("\(playlists.playlists.count) плейлистов")
                    .font(.system(size: 16))
                    .foregroundStyle(LumaTheme.secondary)
            }
            .padding(.top, 24)

            ScrollView {
                PlaylistGrid(openPlaylist: openPlaylist)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 32)
    }
}

struct SearchView: View {
    @EnvironmentObject private var library: LibraryService
    @EnvironmentObject private var playback: PlaybackService
    @State private var selectedFilter = "Всё"
    let searchText: String
    let openAlbum: (String) -> Void
    let openArtist: (String) -> Void

    private var results: [Track] {
        guard !searchText.isEmpty else { return library.tracks }
        let query = searchText.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
        return library.tracks.filter {
            [$0.title, $0.artist, $0.album].contains {
                $0.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current).contains(query)
            }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(searchText.isEmpty ? "Поиск" : "Результаты поиска")
                .font(.system(size: 30, weight: .bold))
                .padding(.top, 24)
            Text(searchText.isEmpty ? "Найдите трек, альбом или исполнителя в своей медиатеке." : "«\(searchText)» · \(results.count) треков")
                .font(.system(size: 16))
                .foregroundStyle(LumaTheme.secondary)
            SegmentPicker(options: ["Всё", "Треки", "Альбомы", "Исполнители"], selection: $selectedFilter)

            if library.tracks.isEmpty {
                EmptyContentView(icon: "magnifyingglass", title: "Медиатека пуста", detail: "Добавьте музыку, чтобы искать по своей коллекции.")
            } else if results.isEmpty {
                EmptyContentView(icon: "magnifyingglass", title: "Ничего не найдено", detail: "Попробуйте изменить поисковый запрос.")
            } else {
                ScrollView {
                    if selectedFilter == "Альбомы" {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 180), spacing: 20)], alignment: .leading, spacing: 20) {
                            ForEach(AlbumSummary.group(results)) { album in
                                AlbumCard(album: album) { openAlbum(album.title) }
                            }
                        }
                    } else if selectedFilter == "Исполнители" {
                        ArtistGrid(artists: Array(Set(results.map(\.artist))).sorted(), openArtist: openArtist)
                    } else {
                        VStack(spacing: 4) {
                            ForEach(Array(results.enumerated()), id: \.element.id) { index, track in
                                TrackRow(track: track, index: index + 1)
                            }
                        }
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 32)
    }
}

struct AlbumDetailView: View {
    @EnvironmentObject private var library: LibraryService
    @EnvironmentObject private var playback: PlaybackService
    let album: String
    let openArtist: (String) -> Void
    let goBack: () -> Void

    private var tracks: [Track] { library.tracks.filter { $0.album == album } }
    private var representative: Track? { tracks.first }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                if let representative {
                    HStack(alignment: .center, spacing: 36) {
                        CoverView(track: representative, size: 270)
                        VStack(alignment: .leading, spacing: 14) {
                            Text("АЛЬБОМ")
                                .font(.system(size: 12, weight: .semibold))
                                .tracking(0.5)
                                .foregroundStyle(LumaTheme.secondary)
                            Text(album).font(.system(size: 48, weight: .bold))
                            Button(representative.artist) { openArtist(representative.artist) }
                                .buttonStyle(.plain)
                                .font(.system(size: 22, weight: .semibold))
                            Text("\(tracks.count) треков · \(formatDuration(tracks.reduce(0) { $0 + $1.duration }))")
                                .font(.system(size: 16))
                                .foregroundStyle(LumaTheme.secondary)
                            HStack(spacing: 12) {
                                Button { playback.setQueue(tracks) } label: {
                                    Label("Слушать", systemImage: "play.fill")
                                        .frame(width: 220, height: 42)
                                }
                                .buttonStyle(.borderedProminent).tint(LumaTheme.accent)
                                .foregroundStyle(Color(hex: 0x182016))
                                Button {} label: {
                                    Label("В медиатеке", systemImage: "checkmark")
                                        .frame(width: 200, height: 42)
                                }
                                .buttonStyle(.bordered)
                                Button {} label: { Image(systemName: "shuffle") }.buttonStyle(.plain)
                            }
                            .padding(.top, 14)
                        }
                    }
                    .padding(.top, 32)
                }

                VStack(spacing: 2) {
                    HStack {
                        Text("#").frame(width: 48, alignment: .leading)
                        Text("НАЗВАНИЕ / ИСПОЛНИТЕЛЬ")
                        Spacer()
                        Text("АЛЬБОМ")
                    }
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(LumaTheme.muted)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 8)

                    ForEach(Array(tracks.enumerated()), id: \.element.id) { index, track in
                        TrackRow(track: track, index: index + 1)
                    }
                }
            }
            .padding(.horizontal, 32)
            .padding(.bottom, 30)
        }
    }
}

struct ArtistDetailView: View {
    @EnvironmentObject private var library: LibraryService
    @EnvironmentObject private var playback: PlaybackService
    let artist: String
    let openAlbum: (String) -> Void

    private var tracks: [Track] { library.tracks.filter { $0.artist == artist } }
    private var albums: [AlbumSummary] { AlbumSummary.group(tracks) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                VStack(alignment: .leading, spacing: 14) {
                    Text("ИСПОЛНИТЕЛЬ В ВАШЕЙ МЕДИАТЕКЕ")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(LumaTheme.secondary)
                    Text(artist).font(.system(size: 54, weight: .bold))
                    Text("\(albums.count) альбомов · \(tracks.count) треков")
                        .font(.system(size: 17))
                        .foregroundStyle(LumaTheme.secondary)
                    Button { playback.setQueue(tracks) } label: {
                        Label("Слушать", systemImage: "play.fill")
                            .frame(width: 220, height: 42)
                    }
                    .buttonStyle(.borderedProminent).tint(LumaTheme.accent)
                    .foregroundStyle(Color(hex: 0x182016))
                }
                .padding(32)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(LumaTheme.panel, in: RoundedRectangle(cornerRadius: 22))
                .padding(.top, 20)

                VStack(alignment: .leading, spacing: 12) {
                    SectionHeading(title: "Популярное у вас", subtitle: nil)
                    ForEach(Array(tracks.prefix(5).enumerated()), id: \.element.id) { index, track in
                        TrackRow(track: track, index: index + 1)
                    }
                }
                if !albums.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        SectionHeading(title: "Альбомы", subtitle: nil)
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 180), spacing: 20)], alignment: .leading) {
                            ForEach(albums) { album in AlbumCard(album: album) { openAlbum(album.title) } }
                        }
                    }
                }
            }
            .padding(.horizontal, 32)
            .padding(.bottom, 28)
        }
    }
}

struct PlaylistDetailView: View {
    @EnvironmentObject private var library: LibraryService
    @EnvironmentObject private var playback: PlaybackService
    @EnvironmentObject private var playlists: PlaylistService
    let playlist: Playlist

    private var tracks: [Track] { playlists.tracks(in: playlist, from: library.tracks) }
    private var coverTracks: [Track] { Array(tracks.prefix(4)) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                HStack(spacing: 28) {
                    PlaylistArtwork(tracks: coverTracks).frame(width: 270, height: 270)
                    VStack(alignment: .leading, spacing: 14) {
                        Text("ВАШ ПЛЕЙЛИСТ")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(LumaTheme.secondary)
                        Text(playlist.name).font(.system(size: 48, weight: .bold))
                        Text("\(tracks.count) треков · изменён \(playlist.modifiedAt.formatted(date: .abbreviated, time: .omitted))")
                            .font(.system(size: 16))
                            .foregroundStyle(LumaTheme.secondary)
                        Button { playback.setQueue(tracks) } label: {
                            Label("Слушать", systemImage: "play.fill")
                                .frame(width: 220, height: 42)
                        }
                        .buttonStyle(.borderedProminent).tint(LumaTheme.accent)
                        .foregroundStyle(Color(hex: 0x182016))
                    }
                }
                .padding(.top, 20)

                if tracks.isEmpty {
                    EmptyContentView(icon: "text.badge.plus", title: "Плейлист пока пуст", detail: "Добавляйте в него треки из медиатеки.")
                } else {
                    VStack(spacing: 4) {
                        ForEach(Array(tracks.enumerated()), id: \.element.id) { index, track in
                            TrackRow(track: track, index: index + 1)
                        }
                    }
                }
            }
            .padding(.horizontal, 32)
            .padding(.bottom, 28)
        }
    }
}

struct FavoritesView: View {
    @EnvironmentObject private var library: LibraryService
    private var tracks: [Track] { library.tracks.filter(\.isFavorite) }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Избранное").font(.system(size: 30, weight: .bold)).padding(.top, 24)
            Text("\(tracks.count) треков, к которым хочется возвращаться.")
                .font(.system(size: 16))
                .foregroundStyle(LumaTheme.secondary)
            if tracks.isEmpty {
                ContentBanner(
                    icon: "heart",
                    title: "Самое близкое — в одном месте",
                    detail: "Сохраняйте треки сердечком. Они всегда будут здесь."
                )
            } else {
                VStack(spacing: 3) {
                    ContentBanner(
                        icon: "heart",
                        title: "Самое близкое — в одном месте",
                        detail: "Ваши любимые треки собраны здесь."
                    )
                    ForEach(Array(tracks.enumerated()), id: \.element.id) { index, track in
                        TrackRow(track: track, index: index + 1)
                    }
                }
            }
            Spacer()
        }
        .padding(.horizontal, 32)
    }
}

struct QueueScreenView: View {
    @EnvironmentObject private var playback: PlaybackService

    var body: some View {
        HStack(alignment: .top, spacing: 32) {
            VStack(alignment: .leading, spacing: 12) {
                Text("Очередь воспроизведения").font(.system(size: 30, weight: .bold))
                Text("Следующие треки будут воспроизведены по порядку.")
                    .font(.system(size: 16))
                    .foregroundStyle(LumaTheme.secondary)
                if playback.queue.isEmpty {
                    EmptyContentView(icon: "text.line.first.and.arrowtriangle.forward", title: "Очередь пуста", detail: "Выберите трек, чтобы начать слушать.")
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
            .frame(maxWidth: .infinity)
            if let current = playback.currentTrack {
                VStack(alignment: .leading, spacing: 14) {
                    Text("СЕЙЧАС ИГРАЕТ").font(.system(size: 11, weight: .semibold)).foregroundStyle(LumaTheme.secondary)
                    CoverView(track: current, size: 280)
                    Text(current.title).font(.system(size: 26, weight: .bold))
                    Text(current.artist).foregroundStyle(LumaTheme.secondary)
                }
                .padding(24)
                .background(LumaTheme.panel, in: RoundedRectangle(cornerRadius: 20))
                .frame(width: 330)
            }
        }
        .padding(32)
    }
}

struct NowPlayingView: View {
    @EnvironmentObject private var playback: PlaybackService
    let openQueue: () -> Void

    var body: some View {
        GeometryReader { proxy in
            let artworkSize = min(440, max(180, proxy.size.width - 422))

            HStack(spacing: 28) {
                if let track = playback.currentTrack {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            Text("СЕЙЧАС ИГРАЕТ").font(.system(size: 12, weight: .semibold)).foregroundStyle(LumaTheme.secondary)
                            Text("Из вашей медиатеки").font(.system(size: 16)).foregroundStyle(LumaTheme.secondary)
                            CoverView(track: track, size: artworkSize)
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(track.title).font(.system(size: 26, weight: .bold))
                                    Text("\(track.artist) · \(track.album)").font(.system(size: 15)).foregroundStyle(LumaTheme.secondary)
                                }
                                Spacer()
                                FavoriteButton(track: track)
                            }
                            Text("ЛОКАЛЬНЫЙ ФАЙЛ")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(LumaTheme.success)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .scrollIndicators(.hidden)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                    VStack(alignment: .leading, spacing: 18) {
                        HStack {
                            Text("Текст песни").font(.system(size: 22, weight: .bold))
                            Spacer()
                            Button(action: openQueue) {
                                Label("Очередь", systemImage: "list.bullet")
                            }.buttonStyle(.plain)
                        }
                        Divider().overlay(LumaTheme.border)
                        EmptyContentView(
                            icon: "quote.opening",
                            title: "Пока без слов",
                            detail: "Для этого трека нет встроенного текста песни."
                        )
                    }
                    .padding(24)
                    .frame(width: 330)
                    .frame(maxHeight: .infinity)
                    .background(LumaTheme.panel.opacity(0.65), in: RoundedRectangle(cornerRadius: 20))
                } else {
                    EmptyContentView(icon: "waveform", title: "Ничего не играет", detail: "Выберите трек в медиатеке.")
                }
            }
            .padding(32)
        }
    }
}

struct MiniPlayerView: View {
    @EnvironmentObject private var playback: PlaybackService
    let close: () -> Void
    let expand: () -> Void

    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(hex: 0x1C2030).opacity(0.95))
                .overlay {
                    RoundedRectangle(cornerRadius: 20)
                        .strokeBorder(LumaTheme.text.opacity(0.14), lineWidth: 1)
                }

            if let track = playback.currentTrack {
                CoverView(track: track, size: 72)
                    .clipShape(RoundedRectangle(cornerRadius: 4))
                    .position(x: 48, y: 48)
            } else {
                RoundedRectangle(cornerRadius: 4)
                    .fill(LumaTheme.panelStrong)
                    .frame(width: 72, height: 72)
                    .overlay {
                        Image(systemName: "music.note")
                            .foregroundStyle(LumaTheme.muted)
                    }
                    .position(x: 48, y: 48)
            }

            VStack(alignment: .leading, spacing: 0) {
                Text(playback.currentTrack?.title ?? "Ничего не играет")
                    .font(.system(size: 14, weight: .semibold))
                    .lineLimit(1)
                Text(playback.currentTrack?.artist ?? "Выберите трек")
                    .font(.system(size: 11))
                    .foregroundStyle(LumaTheme.secondary)
                    .lineLimit(1)

                Spacer(minLength: 0)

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
                .frame(height: 8)

                HStack {
                    Text(formatDuration(playback.elapsed))
                    Spacer()
                    Text(formatDuration(playback.currentTrack?.duration ?? 0))
                }
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(LumaTheme.secondary)
                .padding(.top, 3)
            }
            .frame(width: 266, height: 88, alignment: .topLeading)
            .position(x: 233, y: 56)

            HStack(spacing: 12) {
                Button { playback.previous() } label: {
                    Image(systemName: "backward.end")
                        .frame(width: 24, height: 32)
                }
                .disabled(playback.currentTrack == nil)

                Button { playback.togglePlayback() } label: {
                    Image(systemName: playback.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Color(hex: 0x182016))
                        .frame(width: 40, height: 40)
                        .background(Circle().fill(LumaTheme.accent))
                }
                .disabled(playback.currentTrack == nil)

                Button { playback.next() } label: {
                    Image(systemName: "forward.end")
                        .frame(width: 24, height: 32)
                }
                .disabled(playback.currentTrack == nil)
            }
            .buttonStyle(.plain)
            .foregroundStyle(LumaTheme.text)
            .position(x: 304, y: 38)

            Button(action: expand) {
                Image(systemName: "arrow.up.left.and.arrow.down.right")
                    .font(.system(size: 12, weight: .regular))
                    .foregroundStyle(LumaTheme.secondary)
                    .frame(width: 24, height: 24)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("Развернуть плеер")
            .position(x: 405, y: 24)

            Button(action: close) {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .regular))
                    .foregroundStyle(LumaTheme.secondary)
                    .frame(width: 24, height: 24)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("Вернуться к плееру")
            .position(x: 405, y: 61)
        }
        .buttonStyle(.plain)
        .frame(width: WindowLayout.miniWidth, height: WindowLayout.miniHeight)
    }
}

struct EmptyContentView: View {
    let icon: String
    let title: String
    let detail: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 34, weight: .regular))
                .foregroundStyle(LumaTheme.accentBright)
            Text(title).font(.system(size: 18, weight: .semibold))
            Text(detail)
                .font(.system(size: 13))
                .foregroundStyle(LumaTheme.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 420)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(24)
    }
}

struct ContentBanner: View {
    let icon: String
    let title: String
    let detail: String

    var body: some View {
        HStack(spacing: 28) {
            Image(systemName: icon)
                .font(.system(size: 52, weight: .light))
                .foregroundStyle(LumaTheme.accent)
            VStack(alignment: .leading, spacing: 10) {
                Text(title).font(.system(size: 24, weight: .semibold))
                Text(detail).font(.system(size: 16)).foregroundStyle(LumaTheme.secondary)
            }
            Spacer()
        }
        .padding(32)
        .frame(maxWidth: .infinity, minHeight: 180)
        .background(LumaTheme.panel, in: RoundedRectangle(cornerRadius: 22))
    }
}

struct SectionHeading: View {
    let title: String
    let subtitle: String?

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).font(.system(size: 22, weight: .bold))
            Spacer()
            if let subtitle {
                Text(subtitle).font(.system(size: 12)).foregroundStyle(LumaTheme.secondary)
            }
        }
    }
}

struct AlbumSummary: Identifiable {
    var id: String { "\(artist)-\(title)" }
    let title: String
    let artist: String
    let tracks: [Track]
    var artwork: Data? { tracks.first?.artwork }
    var duration: TimeInterval { tracks.reduce(0) { $0 + $1.duration } }

    static func group(_ tracks: [Track]) -> [AlbumSummary] {
        let groups = Dictionary(grouping: tracks) { "\($0.artist)\u{1F}\($0.album)" }
        return groups.values.compactMap { items in
            guard let first = items.first else { return nil }
            return AlbumSummary(title: first.album, artist: first.artist, tracks: items)
        }
        .sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
    }
}

struct SegmentPicker: View {
    let options: [String]
    @Binding var selection: String

    var body: some View {
        HStack(spacing: 8) {
            ForEach(options, id: \.self) { option in
                Button { selection = option } label: {
                    Text(option)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(selection == option ? LumaTheme.text : LumaTheme.secondary)
                        .padding(.horizontal, 18)
                        .frame(height: 38)
                        .background(
                            Capsule().fill(selection == option ? LumaTheme.accentBright.opacity(0.22) : LumaTheme.panel.opacity(0.6))
                        )
                }
                .buttonStyle(.plain)
                .contextMenu {
                    Button("Удалить плейлист", role: .destructive) {
                        playlists.delete(playlist)
                    }
                }
            }
        }
    }
}

struct AlbumCard: View {
    let album: AlbumSummary
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                CoverView(track: album.tracks[0], size: 190)
                    .frame(maxWidth: .infinity)
                    .aspectRatio(1, contentMode: .fit)
                Text(album.title).font(.system(size: 14, weight: .medium)).lineLimit(1)
                Text("\(album.artist) · альбом")
                    .font(.system(size: 12))
                    .foregroundStyle(LumaTheme.secondary)
                    .lineLimit(1)
            }
        }
        .buttonStyle(.plain)
        .frame(maxWidth: 210, alignment: .leading)
    }
}

struct ArtistGrid: View {
    let artists: [String]
    let openArtist: (String) -> Void

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 160), spacing: 20)], alignment: .leading, spacing: 20) {
            ForEach(artists, id: \.self) { artist in
                Button { openArtist(artist) } label: {
                    VStack(alignment: .leading, spacing: 10) {
                        RoundedRectangle(cornerRadius: 18)
                            .fill(LinearGradient(colors: [LumaTheme.accentBright.opacity(0.55), LumaTheme.panelStrong], startPoint: .topLeading, endPoint: .bottomTrailing))
                            .overlay(Image(systemName: "person.fill").font(.system(size: 44)).foregroundStyle(.white.opacity(0.8)))
                            .frame(height: 150)
                        Text(artist).font(.system(size: 14, weight: .semibold))
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }
}

struct PlaylistGrid: View {
    @EnvironmentObject private var playlists: PlaylistService
    @EnvironmentObject private var library: LibraryService
    let openPlaylist: (UUID) -> Void

    var body: some View {
        if playlists.playlists.isEmpty {
            EmptyContentView(icon: "text.line.first.and.arrowtriangle.forward", title: "Плейлистов пока нет", detail: "Создайте плейлист кнопкой «+» в боковой панели.")
        } else {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 180), spacing: 20)], alignment: .leading, spacing: 20) {
                ForEach(playlists.playlists) { playlist in
                    let tracks = playlists.tracks(in: playlist, from: library.tracks)
                    Button {
                        openPlaylist(playlist.id)
                    } label: {
                        VStack(alignment: .leading, spacing: 8) {
                            PlaylistArtwork(tracks: Array(tracks.prefix(4))).aspectRatio(1, contentMode: .fit)
                            Text(playlist.name).font(.system(size: 14, weight: .semibold))
                            Text("\(tracks.count) треков").font(.system(size: 12)).foregroundStyle(LumaTheme.secondary)
                        }
                        .frame(maxWidth: 210, alignment: .leading)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

struct PlaylistArtwork: View {
    let tracks: [Track]
    private let colors: [Color] = [
        Color(hex: 0x8278CF), Color(hex: 0x6292A8),
        Color(hex: 0xC78170), Color(hex: 0x829A89)
    ]

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size.width
            ZStack {
                if tracks.isEmpty {
                    coverTile(color: colors[0], label: "L / 01", name: "LUMA", size: size)
                } else if tracks.count == 1, let track = tracks.first {
                    coverTile(
                        color: colors[0],
                        label: "L / 01",
                        name: track.album,
                        size: size
                    )
                } else {
                    ForEach(Array(tracks.prefix(4).enumerated()), id: \.element.id) { index, track in
                        coverTile(
                            color: colors[index % colors.count],
                            label: String(format: "L / %02d", index + 1),
                            name: track.album,
                            size: size / 2
                        )
                        .position(
                            x: index.isMultiple(of: 2) ? size * 0.25 : size * 0.75,
                            y: index < 2 ? size * 0.25 : size * 0.75
                        )
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
    }

    private func coverTile(color: Color, label: String, name: String, size: CGFloat) -> some View {
        ZStack(alignment: .bottomLeading) {
            LinearGradient(colors: [color, color.opacity(0.55)], startPoint: .topLeading, endPoint: .bottomTrailing)
            ForEach(0..<4) { ring in
                Circle()
                    .stroke(.white.opacity(0.25), lineWidth: 1)
                    .frame(width: size * (0.32 + CGFloat(ring) * 0.15))
                    .offset(x: size * 0.28, y: -size * 0.28)
            }
            VStack(alignment: .leading) {
                Text(label).font(.system(size: max(8, size * 0.045), weight: .medium))
                Spacer()
                Text(name.uppercased())
                    .font(.system(size: max(12, size * 0.11), weight: .medium))
                    .lineLimit(2)
                    .frame(maxWidth: size * 0.78, alignment: .leading)
            }
            .foregroundStyle(.white.opacity(0.95))
            .padding(size * 0.08)
        }
        .frame(width: size, height: size)
    }
}

struct TrackRow: View {
    @EnvironmentObject private var playback: PlaybackService
    @EnvironmentObject private var library: LibraryService
    @EnvironmentObject private var playlists: PlaylistService
    let track: Track
    var index: Int? = nil
    var playQueue: [Track]? = nil

    private var isCurrent: Bool { playback.currentTrack?.id == track.id }

    var body: some View {
        HStack(spacing: 14) {
            Group {
                if isCurrent && playback.isPlaying {
                    Image(systemName: "pause.fill")
                        .foregroundStyle(LumaTheme.accent)
                        .frame(width: 28)
                } else if let index {
                    Text(String(format: "%02d", index))
                        .foregroundStyle(LumaTheme.muted)
                        .frame(width: 28)
                } else {
                    Image(systemName: "play.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(LumaTheme.secondary)
                        .frame(width: 28)
                }
            }

            Button { playback.play(track, from: playQueue ?? library.tracks) } label: {
                HStack(spacing: 14) {
                    CoverView(track: track, size: 42)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(track.title)
                            .font(.system(size: 14, weight: isCurrent ? .semibold : .medium))
                            .foregroundStyle(isCurrent ? LumaTheme.accent : LumaTheme.text)
                            .lineLimit(1)
                        Text(track.artist)
                            .font(.system(size: 12))
                            .foregroundStyle(LumaTheme.secondary)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 16)
                    Text(track.album)
                        .font(.system(size: 12))
                        .foregroundStyle(LumaTheme.secondary)
                        .lineLimit(1)
                        .frame(maxWidth: 170, alignment: .leading)
                    Text(formatDuration(track.duration))
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundStyle(LumaTheme.secondary)
                        .frame(width: 48, alignment: .trailing)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            FavoriteButton(track: track)
                .frame(width: 28)

            Menu {
                Button("Добавить в очередь", systemImage: "text.line.first.and.arrowtriangle.forward") {
                    playback.enqueue(track)
                }
                if !playlists.playlists.isEmpty {
                    Menu("Добавить в плейлист") {
                        ForEach(playlists.playlists) { playlist in
                            Button(playlist.name) { playlists.add(track, to: playlist) }
                        }
                    }
                }
                Button("Показать в Finder", systemImage: "folder") {
                    if let url = track.url {
                        NSWorkspace.shared.activateFileViewerSelecting([url])
                    }
                }
                Divider()
                Button("Удалить из медиатеки", role: .destructive) {
                    library.remove(track)
                }
            } label: {
                Image(systemName: "ellipsis")
                    .foregroundStyle(LumaTheme.secondary)
                    .frame(width: 28, height: 36)
                    .contentShape(Rectangle())
            }
            .menuStyle(.borderlessButton)
        }
        .padding(.horizontal, 14)
        .frame(height: 56)
        .background {
            if isCurrent {
                RoundedRectangle(cornerRadius: 9).fill(LumaTheme.accentBright.opacity(0.12))
            } else {
                RoundedRectangle(cornerRadius: 9).fill(.white.opacity(0.025))
            }
        }
    }
}

struct FavoriteButton: View {
    @EnvironmentObject private var library: LibraryService
    let track: Track

    private var isFavorite: Bool {
        library.tracks.first(where: { $0.id == track.id })?.isFavorite ?? track.isFavorite
    }

    var body: some View {
        Button { library.toggleFavorite(track) } label: {
            Image(systemName: isFavorite ? "heart.fill" : "heart")
                .font(.system(size: 18))
                .foregroundStyle(isFavorite ? LumaTheme.accent : LumaTheme.secondary)
                .frame(width: 32, height: 32)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(isFavorite ? "Убрать из избранного" : "Добавить в избранное")
    }
}

struct CoverView: View {
    let track: Track
    let size: CGFloat?

    private var colorPair: [Color] {
        let stableHash = track.album.unicodeScalars.reduce(0) { ($0 &* 31) &+ Int($1.value) }
        let colors: [[Color]] = [
            [Color(hex: 0x8278CF), Color(hex: 0x393568)],
            [Color(hex: 0x75A1B8), Color(hex: 0x315A70)],
            [Color(hex: 0xD18A73), Color(hex: 0x71404F)],
            [Color(hex: 0x8FA396), Color(hex: 0x486057)],
            [Color(hex: 0xBC66B7), Color(hex: 0x5C2D70)]
        ]
        return colors[abs(stableHash) % colors.count]
    }

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            if let data = track.artwork, let image = NSImage(data: data) {
                Image(nsImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                GeometryReader { proxy in
                    let side = min(proxy.size.width, proxy.size.height)
                    ZStack(alignment: .bottomLeading) {
                        LinearGradient(colors: colorPair, startPoint: .topLeading, endPoint: .bottomTrailing)
                        ForEach(0..<4) { index in
                            Circle()
                                .stroke(.white.opacity(0.28), lineWidth: max(0.6, side * 0.003))
                                .frame(width: side * (0.34 + CGFloat(index) * 0.16))
                                .offset(x: side * 0.45, y: -side * 0.45)
                        }
                        VStack(alignment: .leading) {
                            Text("L / 01")
                                .font(.system(size: max(8, side * 0.04), weight: .medium))
                            Spacer()
                            Text(track.album.uppercased())
                                .font(.system(size: max(12, side * 0.1), weight: .medium))
                                .lineLimit(2)
                                .frame(maxWidth: side * 0.76, alignment: .leading)
                        }
                        .foregroundStyle(.white)
                        .padding(side * 0.08)
                    }
                }
                .clipped()
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size.map { $0 > 100 ? 14 : 6 } ?? 14))
        .overlay(RoundedRectangle(cornerRadius: size.map { $0 > 100 ? 14 : 6 } ?? 14).stroke(.white.opacity(0.12), lineWidth: 0.75))
    }
}

func formatDuration(_ seconds: TimeInterval) -> String {
    guard seconds.isFinite && seconds > 0 else { return "—" }
    let total = Int(seconds.rounded())
    return String(format: "%d:%02d", total / 60, total % 60)
}
