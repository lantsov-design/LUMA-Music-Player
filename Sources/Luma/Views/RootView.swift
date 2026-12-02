import SwiftUI

enum WindowLayout {
    static let minimumWidth: CGFloat = 1050
    static let minimumHeight: CGFloat = 620
    static let defaultWidth: CGFloat = 1150
    static let defaultHeight: CGFloat = 680
    static let miniWidth: CGFloat = 440
    static let miniHeight: CGFloat = 112
}

enum AppRoute: Hashable {
    case home
    case search
    case library
    case favorites
    case playlists
    case queue
    case settings
    case album(String)
    case artist(String)
    case playlist(UUID)
    case nowPlaying
    case miniPlayer
}

struct RootView: View {
    @EnvironmentObject private var library: LibraryService
    @EnvironmentObject private var playback: PlaybackService
    @EnvironmentObject private var playlists: PlaylistService
    @EnvironmentObject private var windowPresentation: WindowPresentationController
    @State private var route: AppRoute = .home
    @State private var routeBeforeMiniPlayer: AppRoute = .home
    @State private var searchText = ""
    @State private var showingCreatePlaylist = false
    @State private var newPlaylistName = ""

    var body: some View {
        ZStack {
            if route == .miniPlayer {
                Color.clear.ignoresSafeArea()
            } else {
                LinearGradient(
                    colors: [Color(hex: 0x10121C), Color(hex: 0x151A29), Color(hex: 0x132B2E)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
            }

            if route == .miniPlayer {
                MiniPlayerView(
                    close: restoreMainWindow,
                    expand: expandMainWindow
                )
                .frame(width: WindowLayout.miniWidth, height: WindowLayout.miniHeight)
                .transition(.opacity)
                .overlay(alignment: .top) {
                    WindowDragRegion()
                        .frame(height: 12)
                }
            } else {
                mainPlayerLayout
                    .transition(.opacity)
            }
        }
        .frame(
            minWidth: route == .miniPlayer ? WindowLayout.miniWidth : WindowLayout.minimumWidth,
            minHeight: route == .miniPlayer ? WindowLayout.miniHeight : WindowLayout.minimumHeight
        )
        .background {
            WindowAccessor { windowPresentation.attach($0) }
                .frame(width: 0, height: 0)
        }
        .foregroundStyle(LumaTheme.text)
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showingCreatePlaylist) {
            CreatePlaylistSheet(name: $newPlaylistName) {
                playlists.create(name: newPlaylistName)
                newPlaylistName = ""
                showingCreatePlaylist = false
            } cancel: {
                newPlaylistName = ""
                showingCreatePlaylist = false
            }
        }
        .alert("Не удалось добавить музыку", isPresented: Binding(
            get: { library.errorMessage != nil },
            set: { if !$0 { library.errorMessage = nil } }
        )) {
            Button("OK") { library.errorMessage = nil }
        } message: {
            Text(library.errorMessage ?? "")
        }
        .alert("Плейлист", isPresented: Binding(
            get: { playlists.errorMessage != nil },
            set: { if !$0 { playlists.errorMessage = nil } }
        )) {
            Button("OK") { playlists.errorMessage = nil }
        } message: {
            Text(playlists.errorMessage ?? "")
        }
        .alert("Воспроизведение", isPresented: Binding(
            get: { playback.errorMessage != nil },
            set: { if !$0 { playback.errorMessage = nil } }
        )) {
            Button("OK") { playback.errorMessage = nil }
        } message: {
            Text(playback.errorMessage ?? "")
        }
    }

    private var mainPlayerLayout: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                SidebarView(
                    route: $route,
                    createPlaylist: { showingCreatePlaylist = true }
                )
                .frame(width: 216)
                .layoutPriority(1)

                VStack(spacing: 0) {
                    TopBarView(
                        searchText: $searchText,
                        openSearch: { route = .search }
                    )
                    .frame(height: 80)

                    content
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }

            PlayerBarView(
                showingQueue: Binding(
                    get: { route == .queue },
                    set: { if $0 { route = .queue } else if route == .queue { route = .home } }
                ),
                openNowPlaying: { route = .nowPlaying },
                openMiniPlayer: enterMiniPlayer
            )
            .frame(height: 88)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func enterMiniPlayer() {
        guard route != .miniPlayer else { return }
        routeBeforeMiniPlayer = route
        withAnimation(.easeInOut(duration: 0.2)) {
            route = .miniPlayer
        }
        DispatchQueue.main.async {
            windowPresentation.showMiniPlayer()
        }
    }

    private func restoreMainWindow() {
        withAnimation(.easeInOut(duration: 0.2)) {
            route = routeBeforeMiniPlayer
        }
        windowPresentation.restoreMainWindow()
    }

    private func expandMainWindow() {
        withAnimation(.easeInOut(duration: 0.2)) {
            route = .nowPlaying
        }
        windowPresentation.restoreMainWindow()
    }

    @ViewBuilder
    private var content: some View {
        switch route {
        case .home:
            if library.tracks.isEmpty {
                OnboardingView()
            } else {
                HomeView(openAlbum: { route = .album($0) }, openPlaylist: { route = .playlist($0) })
            }
        case .search:
            SearchView(searchText: searchText, openAlbum: { route = .album($0) }, openArtist: { route = .artist($0) })
        case .library:
            LibraryView(
                openAlbum: { route = .album($0) },
                openArtist: { route = .artist($0) },
                openPlaylist: { route = .playlist($0) }
            )
        case .favorites:
            FavoritesView()
        case .playlists:
            PlaylistsView(openPlaylist: { route = .playlist($0) })
        case .queue:
            QueueScreenView()
        case .settings:
            SettingsView()
        case .album(let title):
            AlbumDetailView(
                album: title,
                openArtist: { route = .artist($0) },
                goBack: { route = .library }
            )
        case .artist(let name):
            ArtistDetailView(artist: name, openAlbum: { route = .album($0) })
        case .playlist(let id):
            if let playlist = playlists.playlists.first(where: { $0.id == id }) {
                PlaylistDetailView(playlist: playlist)
            } else {
                EmptyContentView(
                    icon: "music.note.list",
                    title: "Плейлист не найден",
                    detail: "Возможно, он был удалён."
                )
            }
        case .nowPlaying:
            NowPlayingView(openQueue: { route = .queue })
        case .miniPlayer:
            EmptyView()
        }
    }
}

struct SidebarView: View {
    @EnvironmentObject private var library: LibraryService
    @Binding var route: AppRoute
    let createPlaylist: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("LUMA")
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .tracking(-0.7)
                .padding(.leading, 24)
                .padding(.top, 28)
                .padding(.bottom, 32)

            Text("ВАША МУЗЫКА")
                .font(.system(size: 11, weight: .semibold))
                .tracking(0.5)
                .foregroundStyle(LumaTheme.muted)
                .padding(.horizontal, 24)
                .padding(.bottom, 12)

            VStack(spacing: 4) {
                navigationItem("Главная", icon: "house", selected: isSelected(.home)) { route = .home }
                navigationItem("Поиск", icon: "magnifyingglass", selected: isSelected(.search)) { route = .search }
                navigationItem("Медиатека", icon: "rectangle.stack", selected: isSelected(.library)) { route = .library }
                navigationItem("Избранное", icon: "heart", selected: isSelected(.favorites)) { route = .favorites }
            }
            .padding(.horizontal, 12)

            HStack {
                Button {
                    route = .playlists
                } label: {
                    Text("ПЛЕЙЛИСТЫ")
                        .font(.system(size: 11, weight: .semibold))
                        .tracking(0.5)
                        .foregroundStyle(route == .playlists ? LumaTheme.accentBright : LumaTheme.muted)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("Открыть плейлисты")
                Spacer()
                Button(action: createPlaylist) {
                    Image(systemName: "plus")
                        .font(.system(size: 16, weight: .medium))
                        .frame(width: 32, height: 32)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("Создать плейлист")
            }
            .padding(.horizontal, 24)
            .padding(.top, 22)
            .padding(.bottom, 8)

            Spacer(minLength: 12)

            if library.tracks.isEmpty {
                Button(action: library.chooseFolders) {
                    VStack(alignment: .leading, spacing: 9) {
                        Label("Начните с музыки", systemImage: "folder")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(LumaTheme.text)
                        Text("Импортируйте папку")
                            .font(.system(size: 11))
                            .foregroundStyle(LumaTheme.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(LumaTheme.panelStrong.opacity(0.72), in: RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 18)
                .padding(.bottom, 18)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    Label("Вся музыка", systemImage: "folder")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(LumaTheme.text)
                    Text("\(library.tracks.count.formatted()) треков · на Mac")
                        .font(.system(size: 11))
                        .foregroundStyle(LumaTheme.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
                .background(LumaTheme.panelStrong.opacity(0.72), in: RoundedRectangle(cornerRadius: 12))
                .padding(.horizontal, 18)
                .padding(.bottom, 18)
            }

            navigationItem("Настройки", icon: "gearshape", selected: route == .settings) {
                route = .settings
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 18)
        }
        .background(LumaTheme.sidebar)
        .overlay(alignment: .trailing) {
            Rectangle().fill(.white.opacity(0.08)).frame(width: 1)
        }
    }

    private func isSelected(_ target: AppRoute) -> Bool {
        switch (route, target) {
        case (.album, .library), (.artist, .library): return true
        default: return route == target
        }
    }

    private func navigationItem(
        _ title: String,
        icon: String,
        selected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 17, weight: .regular))
                    .frame(width: 20)
                Text(title)
                    .font(.system(size: 14, weight: selected ? .semibold : .regular))
                    .lineLimit(1)
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .foregroundStyle(selected ? LumaTheme.text : LumaTheme.secondary)
            .padding(.horizontal, 14)
            .frame(height: 42)
            .background {
                if selected {
                    RoundedRectangle(cornerRadius: 10).fill(LumaTheme.accentBright.opacity(0.17))
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }
}

struct TopBarView: View {
    @Binding var searchText: String
    let openSearch: () -> Void

    var body: some View {
        HStack(spacing: 20) {
            HStack(spacing: 18) {
                Button {} label: { Image(systemName: "chevron.left") }
                Button {} label: { Image(systemName: "chevron.right") }
            }
            .buttonStyle(.plain)
            .foregroundStyle(LumaTheme.secondary)
            .frame(width: 76, alignment: .leading)

            Spacer(minLength: 0)

            HStack(spacing: 12) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 16))
                    .foregroundStyle(LumaTheme.secondary)
                TextField("Поиск по вашей музыке", text: $searchText)
                    .textFieldStyle(.plain)
                    .onChange(of: searchText) { _, value in
                        if !value.isEmpty { openSearch() }
                    }
                Text("⌘ F")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(LumaTheme.muted)
            }
            .padding(.horizontal, 18)
            .frame(width: 420, height: 44)
            .background(Color(hex: 0x10121C).opacity(0.65), in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(LumaTheme.border.opacity(0.9), lineWidth: 1))
            .onTapGesture(perform: openSearch)

            Spacer(minLength: 0)
            Color.clear.frame(width: 76)
        }
        .padding(.horizontal, 24)
        .overlay(alignment: .bottom) {
            Rectangle().fill(.white.opacity(0.035)).frame(height: 1)
        }
    }
}

struct CreatePlaylistSheet: View {
    @Binding var name: String
    let create: () -> Void
    let cancel: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Новый плейлист").font(.system(size: 18, weight: .bold))
                Spacer()
                Button(action: cancel) { Image(systemName: "xmark") }.buttonStyle(.plain)
            }
            Text("Название")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(LumaTheme.secondary)
            TextField("Например, «Вечерний свет»", text: $name)
                .textFieldStyle(.plain)
                .padding(12)
                .background(Color(hex: 0x202335), in: RoundedRectangle(cornerRadius: 8))
                .onSubmit(create)
            Text("Название можно изменить позже.")
                .font(.system(size: 11))
                .foregroundStyle(LumaTheme.muted)
            HStack {
                Spacer()
                Button("Отмена", action: cancel)
                    .buttonStyle(.bordered)
                Button(action: create) {
                    Label("Создать", systemImage: "plus")
                        .frame(width: 120)
                }
                .buttonStyle(.borderedProminent)
                .tint(LumaTheme.accent)
                .foregroundStyle(Color(hex: 0x182016))
                .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(22)
        .frame(width: 440)
        .background(LumaTheme.panelStrong)
        .preferredColorScheme(.dark)
    }
}
