import SwiftUI
import PriorCore

/// Colour tokens from the PRIOR design kit. Two themes: `sabah` (07:00–21:59) and `gece`.
struct Palette {
    let ground: Color
    let surface: Color
    let ink: Color
    let muted: Color
    let hairline: Color
    let weight50: Color
    let weight70: Color
    let weight85: Color
    let weight99: Color
    let hit: Color
    let miss: Color

    static let sabah = Palette(
        ground: Color(hex: 0xF4EFE6), surface: Color(hex: 0xFBF8F2), ink: Color(hex: 0x16130F),
        muted: Color(hex: 0x6B6358), hairline: Color(hex: 0xD9D1C3),
        weight50: Color(hex: 0xE7DFD1), weight70: Color(hex: 0xB5AA98),
        weight85: Color(hex: 0x5E564B), weight99: Color(hex: 0x16130F),
        hit: Color(hex: 0x1746A8), miss: Color(hex: 0xB0440A)
    )

    static let gece = Palette(
        ground: Color(hex: 0x100E0B), surface: Color(hex: 0x1A1713), ink: Color(hex: 0xF4EFE6),
        muted: Color(hex: 0xA39A8A), hairline: Color(hex: 0x322D26),
        weight50: Color(hex: 0x26221C), weight70: Color(hex: 0x4A443A),
        weight85: Color(hex: 0xA39A8A), weight99: Color(hex: 0xF4EFE6),
        hit: Color(hex: 0x5B8DEF), miss: Color(hex: 0xFFA05C)
    )

    /// Card background for a confidence tier.
    func card(_ tier: WeightTier) -> Color {
        switch tier {
        case .w50: return weight50
        case .w70: return weight70
        case .w85: return weight85
        case .w99: return weight99
        }
    }

    /// Text colour on a card of that tier: ink on the two light tiers, ground on the two heavy ones.
    func onCard(_ tier: WeightTier) -> Color {
        switch tier {
        case .w50, .w70: return ink
        case .w85, .w99: return ground
        }
    }
}

private struct PaletteKey: EnvironmentKey {
    static let defaultValue = Palette.sabah
}

extension EnvironmentValues {
    var palette: Palette {
        get { self[PaletteKey.self] }
        set { self[PaletteKey.self] = newValue }
    }
}

enum Space {
    static let s1: CGFloat = 4
    static let s2: CGFloat = 8
    static let s4: CGFloat = 16
    static let s6: CGFloat = 24
    static let s10: CGFloat = 40
}

enum Radius {
    static let sm: CGFloat = 8
    static let card: CGFloat = 28
}
