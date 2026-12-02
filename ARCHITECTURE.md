# Architecture — Luma

## Модули

- `Models`: данные трека и плейлиста.
- `LibraryService`: security-scoped bookmarks в sandbox, bookmarks без scope в локальной сборке, сканирование файлов, чтение метаданных и обложек через AVFoundation.
- `PlaybackService`: редактируемая очередь, воспроизведение через AVAudioPlayer, удержание security-scoped доступа на время проигрывания, удалённые команды и Now Playing.
- `PlaylistService`: локальное сохранение пользовательских плейлистов и ссылок на треки.
- `UI`: SwiftUI shell, sidebar, медиатека, поиск, плейлист, очередь и настройки.
- `MenuBarController`: AppKit status item и menu bar player.

## Потоки данных

1. Пользователь выбирает папку через NSOpenPanel.
2. Bookmark сохраняется в UserDefaults.
3. LibraryService сканирует папки вне основного потока и публикует треки в `@MainActor`.
4. Идентификатор трека детерминирован от пути файла, чтобы ссылки в плейлистах и избранном переживали пересканирование.
5. PlaybackService принимает треки и воспроизводит локальный URL через AVAudioPlayer.
6. MPRemoteCommandCenter и MPNowPlayingInfoCenter отражают текущее состояние.

## Тестируемость

- XCTest покрывает очередь, навигацию треков, стабильные идентификаторы, плейлисты и форматирование длительности.
- UI-сценарии и импорты требуют нативного UI-тестового таргета на реальном macOS/Xcode.
