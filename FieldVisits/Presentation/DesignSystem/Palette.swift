import SwiftUI
import UIKit

/// Colours from the design canvas, each with a light and a dark value.
enum Palette {
    /// Text, icons and tints.
    static let accent = Color(light: 0x0A6B63, dark: 0x5ECFC1)
    /// Fill behind white text (primary buttons).
    static let accentFill = Color(light: 0x0A6B63, dark: 0x0A6B63)
    static let background = Color(light: 0xF2F2F7, dark: 0x0E0F11)
    static let card = Color(light: 0xFFFFFF, dark: 0x1C1C1E)
    static let primaryText = Color(light: 0x1C1C1E, dark: 0xF2F2F7)
    static let secondaryText = Color(light: 0x5F5F66, dark: 0xA1A1A8)
    static let bodyText = Color(light: 0x3C3C43, dark: 0xD1D1D6)
    static let online = Color(light: 0x2E9E57, dark: 0x3DD47A)
    static let offlineBanner = Color(light: 0x2B2F36, dark: 0x2C2C2E)
    static let offlineBannerDetail = Color(light: 0xD6D9DE, dark: 0xD6D9DE)
    static let error = Color(light: 0xA8361A, dark: 0xFFA48C)
    static let selectedFill = Color(light: 0xE2F1EF, dark: 0x123B37)
    static let selectedText = Color(light: 0x06504A, dark: 0x9BE6DC)
    static let unselectedRing = Color(light: 0xAEAEB2, dark: 0x636366)

    struct BadgeColors {
        let foreground: Color
        let background: Color
    }

    static func badge(for status: SyncStatus) -> BadgeColors {
        switch status {
        case .synced:
            BadgeColors(foreground: Color(light: 0x1E6B36, dark: 0x7EE2A0), background: Color(light: 0xE3F3E8, dark: 0x173A24))
        case .syncing:
            BadgeColors(foreground: Color(light: 0x1A56A8, dark: 0x9CC3FF), background: Color(light: 0xE4EDFA, dark: 0x1A2D4D))
        case .pending:
            BadgeColors(foreground: Color(light: 0x4A5567, dark: 0xC3CAD6), background: Color(light: 0xE9ECF1, dark: 0x2A2F38))
        case .failed:
            BadgeColors(foreground: Color(light: 0xA8361A, dark: 0xFFA48C), background: Color(light: 0xFCE9E3, dark: 0x4A1F14))
        }
    }
}

extension Color {
    /// A colour that follows the system light/dark appearance.
    init(light: UInt32, dark: UInt32) {
        self.init(UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

private extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}
