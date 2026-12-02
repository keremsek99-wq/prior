import SwiftUI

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

/// Fraunces for the serif, Geist for the sans, Geist Mono for the figures.
/// `.weight` selects the variable axis. A missing face falls back to the system font of that size.
enum PriorFont {
    static let display = Font.custom("Fraunces", size: 96, relativeTo: .largeTitle).weight(.medium)
    static let stake = Font.custom("Fraunces", size: 64, relativeTo: .largeTitle).weight(.medium)
    static let title = Font.custom("Fraunces", size: 28, relativeTo: .title).weight(.medium)
    static let cardTitle = Font.custom("Fraunces", size: 22, relativeTo: .title2).weight(.medium)
    static let body = Font.custom("Geist", size: 16, relativeTo: .body)
    static let button = Font.custom("Geist", size: 16, relativeTo: .body).weight(.medium)
    static let label = Font.custom("Geist", size: 13, relativeTo: .caption).weight(.medium)
    static let caption = Font.custom("Geist", size: 12, relativeTo: .caption)
    static let data = Font.custom("Geist Mono", size: 13, relativeTo: .caption).weight(.medium)
}
