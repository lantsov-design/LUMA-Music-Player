import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var library: LibraryService
    @EnvironmentObject private var playback: PlaybackService
    @AppStorage("luma.theme") private var theme = "Тёмная"
    @AppStorage("luma.reduceTransparency") private var reduceTransparency = false
    @AppStorage("luma.reduceMotion") private var reduceMotion = false
    @AppStorage("luma.crossfade") private var crossfade = 0.0
    @AppStorage("luma.normalize") private var normalizeVolume = false
    @AppStorage("luma.followSystemOutput") private var followSystemOutput = true
    @State private var showingEqualizer = false

    private let columns = [GridItem(.flexible(), spacing: 20), GridItem(.flexible(), spacing: 20)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("Настройки").font(.system(size: 30, weight: .bold))
                    Text("Музыка должна звучать так, как нравится вам.")
                        .font(.system(size: 16))
                        .foregroundStyle(LumaTheme.secondary)
                }
                .padding(.top, 24)

                LazyVGrid(columns: columns, alignment: .leading, spacing: 20) {
                    audioOutputCard
                    playbackCard
                    appearanceCard
                    libraryCard
                }

                HStack(spacing: 0) {
                    Text("Быстрые действия").font(.system(size: 14, weight: .semibold))
                    Spacer()
                    shortcut("Пробел", "пауза / пуск")
                    Spacer()
                    shortcut("⌘ F", "поиск")
                    Spacer()
                    shortcut("⌘ O", "импорт")
                }
                .padding(.horizontal, 22)
                .padding(.vertical, 16)
                .background(Color(hex: 0x10121C).opacity(0.55), in: RoundedRectangle(cornerRadius: 14))
                .padding(.bottom, 24)
            }
            .padding(.horizontal, 32)
        }
        .sheet(isPresented: $showingEqualizer) {
            EqualizerWindow()
        }
        .alert("Не удалось добавить музыку", isPresented: Binding(
            get: { library.errorMessage != nil },
            set: { if !$0 { library.errorMessage = nil } }
        )) {
            Button("OK") { library.errorMessage = nil }
        } message: {
            Text(library.errorMessage ?? "")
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

    private var audioOutputCard: some View {
        SettingsCard(title: "Аудиовыход", icon: "display") {
            HStack {
                Text("Системное устройство")
                Spacer()
                Image(systemName: "checkmark").foregroundStyle(LumaTheme.accent)
            }
            .padding(14)
            .background(Color(hex: 0x202335), in: RoundedRectangle(cornerRadius: 9))

            SettingToggleRow(title: "Следовать системному устройству", isOn: $followSystemOutput)

            HStack {
                Text("Формат вывода").foregroundStyle(LumaTheme.secondary)
                Spacer()
                Text("Системный").foregroundStyle(LumaTheme.secondary)
            }
            .font(.system(size: 13))
        }
    }

    private var playbackCard: some View {
        SettingsCard(title: "Воспроизведение", icon: "music.note") {
            SettingToggleRow(title: "Нормализация громкости", isOn: $normalizeVolume)
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Плавный переход").font(.system(size: 13))
                    Spacer()
                    Text(crossfade == 0 ? "Выкл." : "\(Int(crossfade)) с")
                        .font(.system(size: 12))
                        .foregroundStyle(LumaTheme.secondary)
                }
                Slider(value: $crossfade, in: 0...12, step: 1)
                    .tint(LumaTheme.accent)
            }
            Button {
                showingEqualizer = true
            } label: {
                HStack {
                    Text("Эквалайзер: ровный")
                    Spacer()
                    Image(systemName: "chevron.right")
                }
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(LumaTheme.accentBright)
            }
            .buttonStyle(.plain)
        }
    }

    private var appearanceCard: some View {
        SettingsCard(title: "Внешний вид", icon: "viewfinder") {
            HStack {
                Text("Тема").font(.system(size: 13))
                Spacer()
                Picker("Тема", selection: $theme) {
                    Text("Тёмная").tag("Тёмная")
                    Text("Системная").tag("Системная")
                    Text("Светлая").tag("Светлая")
                }
                .labelsHidden()
                .frame(width: 130)
            }
            SettingToggleRow(title: "Уменьшить прозрачность", isOn: $reduceTransparency)
            SettingToggleRow(title: "Уменьшить движение", isOn: $reduceMotion)
            Text("Учитываются также настройки macOS")
                .font(.system(size: 11))
                .foregroundStyle(LumaTheme.muted)
        }
    }

    private var libraryCard: some View {
        SettingsCard(title: "Медиатека", icon: "folder") {
            VStack(alignment: .leading, spacing: 5) {
                Text(library.selectedFolderNames.isEmpty
                     ? "Папки и файлы на этом Mac"
                     : library.selectedFolderNames.joined(separator: ", "))
                    .font(.system(size: 13))
                    .lineLimit(2)
                Text("\(library.tracks.count.formatted()) треков")
                    .font(.system(size: 12))
                    .foregroundStyle(LumaTheme.secondary)
            }
            HStack {
                Button(action: library.rescan) {
                    Label(library.isScanning ? "Сканирование…" : "Пересканировать", systemImage: "arrow.clockwise")
                }
                .disabled(library.isScanning)
                Spacer()
                Button("Добавить папку", systemImage: "plus", action: library.chooseFolders)
                    .buttonStyle(.borderedProminent)
                    .tint(LumaTheme.accent)
                    .foregroundStyle(Color(hex: 0x182016))
            }
            Button(action: library.chooseFiles) {
                Label("Добавить отдельные аудиофайлы", systemImage: "music.note")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(LumaTheme.accentBright)
            }
            .buttonStyle(.plain)
        }
    }

    private func shortcut(_ keys: String, _ description: String) -> some View {
        HStack(spacing: 6) {
            Text(keys).foregroundStyle(LumaTheme.secondary)
            Text(description).foregroundStyle(LumaTheme.muted)
        }
        .font(.system(size: 12))
    }
}

private struct SettingsCard<Content: View>: View {
    let title: String
    let icon: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Label(title, systemImage: icon)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(LumaTheme.text)
            content
        }
        .padding(20)
        .frame(maxWidth: .infinity, minHeight: 220, alignment: .topLeading)
        .background(LumaTheme.panel, in: RoundedRectangle(cornerRadius: 20))
    }
}

private struct SettingToggleRow: View {
    let title: String
    @Binding var isOn: Bool

    var body: some View {
        Toggle(title, isOn: $isOn)
            .toggleStyle(.switch)
            .tint(LumaTheme.accent)
            .font(.system(size: 13))
    }
}

private struct EqualizerWindow: View {
    @State private var gains = Array(repeating: 0.0, count: 10)
    @Environment(\.dismiss) private var dismiss

    private let bands = ["32", "64", "125", "250", "500", "1k", "2k", "4k", "8k", "16k"]
    private let presets = ["Ровный", "Бас", "Рок", "Классика", "Джаз"]

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            HStack {
                Text("Эквалайзер").font(.system(size: 22, weight: .bold))
                Spacer()
                Picker("Пресет", selection: .constant("Ровный")) {
                    ForEach(presets, id: \.self) { Text($0) }
                }
                .frame(width: 150)
            }
            HStack(alignment: .center, spacing: 12) {
                ForEach(bands.indices, id: \.self) { index in
                    VStack(spacing: 10) {
                        Text("\(Int(gains[index])) dB")
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(LumaTheme.secondary)
                        Slider(value: $gains[index], in: -6...6, step: 0.5)
                            .rotationEffect(.degrees(-90))
                            .frame(width: 36, height: 190)
                            .tint(LumaTheme.accent)
                        Text(bands[index]).font(.system(size: 10)).foregroundStyle(LumaTheme.secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            HStack {
                Button("Сбросить") { gains = Array(repeating: 0, count: 10) }
                Spacer()
                Button("Готово") { dismiss() }
                    .buttonStyle(.borderedProminent)
                    .tint(LumaTheme.accent)
                    .foregroundStyle(Color(hex: 0x182016))
            }
        }
        .padding(24)
        .frame(width: 720, height: 360)
        .background(Color(hex: 0x2C3046))
        .preferredColorScheme(.dark)
    }
}
