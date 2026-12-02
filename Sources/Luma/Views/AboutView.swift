import AppKit
import SwiftUI

struct AboutView: View {
    @State private var didCopyCardNumber = false
    @State private var copyFailed = false

    private let cardNumber = "2204320696088658"

    var body: some View {
        VStack(spacing: 20) {
            VStack(spacing: 10) {
                Image(systemName: "waveform")
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(LumaTheme.accent)
                    .frame(width: 72, height: 72)
                    .background(LumaTheme.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 22))

                Text("Luma")
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .foregroundStyle(LumaTheme.text)

                Text("Музыка — рядом")
                    .font(.system(size: 14))
                    .foregroundStyle(LumaTheme.secondary)
            }
            .padding(.top, 8)

            VStack(spacing: 14) {
                infoRow(icon: "person.fill", title: "Автор разработки", detail: "Александр Ланцов · Alexandr Lantsov")
                Divider().overlay(LumaTheme.border)
                infoRow(icon: "doc.text.fill", title: "Лицензия", detail: "PolyForm Noncommercial 1.0.0")
            }
            .padding(18)
            .background(LumaTheme.panel, in: RoundedRectangle(cornerRadius: 18))

            VStack(alignment: .leading, spacing: 14) {
                Label("Поддержать автора", systemImage: "heart.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(LumaTheme.accent)

                Text("Если вам нравится Luma и вы хотите поддержать её разработку, можно сделать перевод на банковскую карту.")
                    .font(.system(size: 13))
                    .foregroundStyle(LumaTheme.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 12) {
                    Text("МИР")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(LumaTheme.text)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 6)
                        .background(LumaTheme.panelStrong, in: Capsule())

                    Text("2204 3206 9609 8658")
                        .font(.system(size: 15, weight: .medium, design: .monospaced))
                        .foregroundStyle(LumaTheme.text)
                        .textSelection(.enabled)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(LumaTheme.background.opacity(0.65), in: RoundedRectangle(cornerRadius: 12))

                Button {
                    let pasteboard = NSPasteboard.general
                    pasteboard.clearContents()
                    didCopyCardNumber = pasteboard.setString(cardNumber, forType: .string)
                    copyFailed = !didCopyCardNumber
                } label: {
                    Label(
                        copyFailed ? "Не удалось скопировать" : (didCopyCardNumber ? "Реквизиты скопированы" : "Скопировать реквизиты"),
                        systemImage: copyFailed ? "exclamationmark.triangle" : (didCopyCardNumber ? "checkmark" : "doc.on.doc")
                    )
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(LumaTheme.accentBright)
            }
            .padding(18)
            .background(LumaTheme.panel, in: RoundedRectangle(cornerRadius: 18))
        }
        .padding(28)
        .frame(width: 460)
        .background(
            LinearGradient(
                colors: [LumaTheme.background, Color(hex: 0x1B2030)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .preferredColorScheme(.dark)
    }

    private func infoRow(icon: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(LumaTheme.accentBright)
                .frame(width: 20)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(LumaTheme.muted)
                Text(detail)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(LumaTheme.text)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
    }
}
