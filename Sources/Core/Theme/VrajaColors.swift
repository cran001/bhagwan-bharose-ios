import SwiftUI

// MARK: - Brand & Surface Color Tokens (1:1 parity with Android Color.kt & Theme.kt)

public enum VrajaColors {
    // --- Sacred Warm Dark ---
    public static let darkBackground = Color(hex: 0x0F0A05)
    public static let darkSurface = Color(hex: 0x1A1209)
    public static let darkCardRaised = Color(hex: 0x241809)
    public static let darkSurfaceVariant = Color(hex: 0x2A1F10)
    public static let darkSurfaceContainerHighest = Color(hex: 0x2F2922)
    public static let darkPrimaryText = Color(hex: 0xFFF8E1)
    public static let darkOnSurfaceVariant = Color(hex: 0xC9B79A)
    public static let darkSecondaryText = Color(hex: 0x8A9AAB)
    public static let darkBrandText = Color(hex: 0xFFB74D)
    public static let darkOnBrand = Color(hex: 0x2C1A06)
    public static let darkOutline = Color(hex: 0x8B6914)
    public static let darkOutlineVariant = Color(hex: 0x3D2E14)
    public static let darkError = Color(hex: 0xCF6679)
    public static let darkErrorSurface = Color(hex: 0x3A1410)

    // --- Aged Manuscript Light ---
    public static let agedBackground = Color(hex: 0xFDF6E3)
    public static let agedSurface = Color(hex: 0xFDF6E3)
    public static let agedCard = Color(hex: 0xFAF0D7)
    public static let agedCardRaised = Color(hex: 0xF6EACB)
    public static let agedSurfaceContainerHighest = Color(hex: 0xF1E3C0)
    public static let agedBorder = Color(hex: 0xE8D5B0)
    public static let agedOnBg = Color(hex: 0x2C1A06)
    public static let agedSecondary = Color(hex: 0x8B6914)
    public static let agedBrand = Color(hex: 0xFF9500)
    public static let agedBrandText = Color(hex: 0x8F4E00)
    public static let agedOnBrand = Color(hex: 0x2C1A06)
    public static let agedOutline = Color(hex: 0xA88743)
    public static let agedOnSurfaceVariant = Color(hex: 0x7D5E12)
    public static let agedError = Color(hex: 0x9A2B18)
    public static let agedOnError = Color(hex: 0xFFF8E1)
    public static let agedErrorBg = Color(hex: 0xF7E2D6)
    public static let agedTertiary = Color(hex: 0x0F6F66)
    public static let agedTertiaryContainer = Color(hex: 0xD6F2EE)

    // --- Shared Accents ---
    public static let accentSaffron = Color(hex: 0xF9A825)
    public static let accentPeacock = Color(hex: 0x26A69A)

    // --- Verse of the Day 3-stop gradient ---
    public static let verseGradientTop = Color(hex: 0x8F4E00)
    public static let verseGradientMid = Color(hex: 0x5A2D00)
    public static let verseGradientBottom = Color(hex: 0x2A1602)

    // --- Sticky Note Tints ---
    public static let noteTintsLight: [Color] = [
        Color(hex: 0xFFF9C4), // saffron
        Color(hex: 0xE3F2FD), // krishna blue
        Color(hex: 0xFCE4EC), // lotus pink
        Color(hex: 0xE8F5E8), // sacred green
        Color(hex: 0xF3E5F5), // sacred violet
        Color(hex: 0xFFF3E0), // sacred orange
        Color(hex: 0xE0F2F1), // tulsi
        Color(hex: 0xFFFDE7)  // sacred gold
    ]

    public static let noteTintsDark: [Color] = [
        Color(hex: 0x3A3218),
        Color(hex: 0x16283A),
        Color(hex: 0x3A1E29),
        Color(hex: 0x1B3020),
        Color(hex: 0x2C1F38),
        Color(hex: 0x3A2A15),
        Color(hex: 0x13302C),
        Color(hex: 0x3A351A)
    ]

    public static let noteHexPalette: [String] = [
        "#FFF9C4", "#E3F2FD", "#FCE4EC", "#E8F5E8",
        "#F3E5F5", "#FFF3E0", "#E0F2F1", "#FFFDE7"
    ]

    // --- Category Badges (108 Names) ---
    public static let categoryQualityLight = Color(hex: 0x10645C)
    public static let categoryQualityDark = Color(hex: 0x6BDDD0)
    public static let categoryPastimeLight = Color(hex: 0x8A4A00)
    public static let categoryPastimeDark = Color(hex: 0xFFB874)
    public static let categoryFormLight = Color(hex: 0x8F4E00)
    public static let categoryFormDark = Color(hex: 0xFFBD7F)
    public static let categoryRelationshipLight = Color(hex: 0x9A3560)
    public static let categoryRelationshipDark = Color(hex: 0xE8A0BF)
    public static let categoryAbodeLight = Color(hex: 0x2C6B33)
    public static let categoryAbodeDark = Color(hex: 0x81C784)

    // --- Auspicious / Inauspicious ---
    public static let auspiciousLight = Color(hex: 0x2C6B33)
    public static let auspiciousDark = Color(hex: 0x81C784)
    public static let inauspiciousLight = Color(hex: 0x9A3E28)
    public static let inauspiciousDark = Color(hex: 0xFFAB91)
}

public extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }

    init(hexString: String) {
        let cleaned = hexString
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "#", with: "")
        var value: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&value)
        if cleaned.count == 8 {
            let a = Double((value >> 24) & 0xFF) / 255.0
            let r = Double((value >> 16) & 0xFF) / 255.0
            let g = Double((value >> 8) & 0xFF) / 255.0
            let b = Double(value & 0xFF) / 255.0
            self.init(.sRGB, red: r, green: g, blue: b, opacity: a)
        } else {
            self.init(hex: UInt32(value & 0xFFFFFF))
        }
    }
}
