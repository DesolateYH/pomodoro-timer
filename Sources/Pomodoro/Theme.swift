import AppKit
import PomodoroCore
import SwiftUI

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: alpha
        )
    }
}

private extension NSColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(
            srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha
        )
    }

    static func dynamic(light: UInt32, dark: UInt32) -> NSColor {
        NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            return NSColor(hex: isDark ? dark : light)
        }
    }
}

/// Warm paper-and-tomato palette that adapts to light and dark appearances.
enum Theme {
    static let background = Color(nsColor: .dynamic(light: 0xFBF6EF, dark: 0x1D1917))
    static let card = Color(nsColor: .dynamic(light: 0xFFFFFF, dark: 0x2A2420))
    static let cardStroke = Color(nsColor: .dynamic(light: 0xF0E5DA, dark: 0x3B322C))
    static let textPrimary = Color(nsColor: .dynamic(light: 0x2B2420, dark: 0xF7EFE6))
    static let textSecondary = Color(nsColor: .dynamic(light: 0x8B7B6F, dark: 0xB6A79B))
    static let textTertiary = Color(nsColor: .dynamic(light: 0xAA9B90, dark: 0x85786D))
    static let track = Color(nsColor: .dynamic(light: 0xF0E4D8, dark: 0x3A302A))
    static let trackSoft = Color(nsColor: .dynamic(light: 0xF4ECE3, dark: 0x322A25))

    static let focus = Color(nsColor: .dynamic(light: 0xE4573D, dark: 0xFF7A5F))
    static let shortBreak = Color(nsColor: .dynamic(light: 0x2A9D8F, dark: 0x4FC4B4))
    static let longBreak = Color(nsColor: .dynamic(light: 0x4C63C7, dark: 0x8498FF))
    static let success = Color(nsColor: .dynamic(light: 0x2A9D6B, dark: 0x54C68F))

    static func accent(for phase: PomodoroPhase) -> Color {
        switch phase {
        case .focus:
            return focus
        case .shortBreak:
            return shortBreak
        case .longBreak:
            return longBreak
        }
    }
}

enum AppMetrics {
    static let popoverWidth: CGFloat = 340
    static let popoverHeight: CGFloat = 540

    static var popoverSize: NSSize {
        NSSize(width: popoverWidth, height: popoverHeight)
    }
}
