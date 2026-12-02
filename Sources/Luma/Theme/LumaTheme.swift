import SwiftUI

enum LumaTheme {
    static let background = Color(hex: 0x10121C)
    static let sidebar = Color(hex: 0x1C2030).opacity(0.88)
    static let panel = Color(hex: 0x2C3046).opacity(0.72)
    static let panelStrong = Color(hex: 0x2C3046)
    static let text = Color(hex: 0xF5F4FB)
    static let secondary = Color(hex: 0xB6BACD)
    static let muted = Color(hex: 0x9298AF)
    static let accent = Color(hex: 0xD5F68C)
    static let accentBright = Color(hex: 0xBBA8FF)
    static let danger = Color(hex: 0xFF9CA8)
    static let success = Color(hex: 0xA6E4CB)
    static let border = Color(hex: 0x40455D)
}

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }
}
