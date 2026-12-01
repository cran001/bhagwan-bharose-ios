import SwiftUI

public enum VrajaShapes {
    public static let extraSmall: CGFloat = 4
    public static let small: CGFloat = 8
    public static let medium: CGFloat = 16
    public static let large: CGFloat = 24
    public static let extraLarge: CGFloat = 28
}

public struct VrajaThemePalette: Sendable {
    public let isDark: Bool
    public let primary: Color
    public let onPrimary: Color
    public let primaryContainer: Color
    public let onPrimaryContainer: Color
    public let secondary: Color
    public let secondaryContainer: Color
    public let onSecondaryContainer: Color
    public let tertiary: Color
    public let background: Color
    public let surface: Color
    public let surfaceVariant: Color
    public let surfaceContainer: Color
    public let surfaceContainerHigh: Color
    public let onBackground: Color
    public let onSurface: Color
    public let onSurfaceVariant: Color
    public let outline: Color
    public let outlineVariant: Color
    public let error: Color
    public let onError: Color
    public let errorContainer: Color
    public let auspicious: Color
    public let inauspicious: Color
    public let noteTints: [Color]

    public static let light = VrajaThemePalette(
        isDark: false,
        primary: VrajaColors.agedBrandText,
        onPrimary: Color(hex: 0xFFF8E1),
        primaryContainer: VrajaColors.agedBrand,
        onPrimaryContainer: VrajaColors.agedOnBrand,
        secondary: VrajaColors.agedSecondary,
        secondaryContainer: Color(hex: 0xF3E6C4),
        onSecondaryContainer: Color(hex: 0x3D2E14),
        tertiary: VrajaColors.agedTertiary,
        background: VrajaColors.agedBackground,
        surface: VrajaColors.agedSurface,
        surfaceVariant: VrajaColors.agedCard,
        surfaceContainer: VrajaColors.agedCard,
        surfaceContainerHigh: VrajaColors.agedCardRaised,
        onBackground: VrajaColors.agedOnBg,
        onSurface: VrajaColors.agedOnBg,
        onSurfaceVariant: VrajaColors.agedOnSurfaceVariant,
        outline: VrajaColors.agedOutline,
        outlineVariant: VrajaColors.agedBorder,
        error: VrajaColors.agedError,
        onError: VrajaColors.agedOnError,
        errorContainer: VrajaColors.agedErrorBg,
        auspicious: VrajaColors.auspiciousLight,
        inauspicious: VrajaColors.inauspiciousLight,
        noteTints: VrajaColors.noteTintsLight
    )

    public static let dark = VrajaThemePalette(
        isDark: true,
        primary: VrajaColors.accentSaffron,
        onPrimary: VrajaColors.darkBackground,
        primaryContainer: Color(hex: 0xFF9500),
        onPrimaryContainer: Color(hex: 0xFFF8E1),
        secondary: VrajaColors.accentPeacock,
        secondaryContainer: Color(hex: 0x1A3A37),
        onSecondaryContainer: Color(hex: 0xB2DFDB),
        tertiary: VrajaColors.accentPeacock,
        background: VrajaColors.darkBackground,
        surface: VrajaColors.darkSurface,
        surfaceVariant: VrajaColors.darkSurfaceVariant,
        surfaceContainer: VrajaColors.darkSurface,
        surfaceContainerHigh: VrajaColors.darkCardRaised,
        onBackground: VrajaColors.darkPrimaryText,
        onSurface: VrajaColors.darkPrimaryText,
        onSurfaceVariant: VrajaColors.darkOnSurfaceVariant,
        outline: VrajaColors.darkOutline,
        outlineVariant: VrajaColors.darkOutlineVariant,
        error: VrajaColors.darkError,
        onError: VrajaColors.darkBackground,
        errorContainer: VrajaColors.darkErrorSurface,
        auspicious: VrajaColors.auspiciousDark,
        inauspicious: VrajaColors.inauspiciousDark,
        noteTints: VrajaColors.noteTintsDark
    )

    public static func forPreference(_ preference: String, systemColorScheme: ColorScheme) -> VrajaThemePalette {
        switch preference {
        case "Light":
            return .light
        case "Dark":
            return .dark
        default:
            return systemColorScheme == .dark ? .dark : .light
        }
    }
}

private struct VrajaPaletteKey: EnvironmentKey {
    static let defaultValue: VrajaThemePalette = .light
}

public extension EnvironmentValues {
    var vrajaPalette: VrajaThemePalette {
        get { self[VrajaPaletteKey.self] }
        set { self[VrajaPaletteKey.self] = newValue }
    }
}

public struct VrajaThemeModifier: ViewModifier {
    @Environment(\.colorScheme) private var systemScheme
    let themePreference: String

    public func body(content: Content) -> some View {
        let palette = VrajaThemePalette.forPreference(themePreference, systemColorScheme: systemScheme)
        content
            .environment(\.vrajaPalette, palette)
            .preferredColorScheme(preferredColorScheme(for: themePreference))
            .tint(palette.primary)
    }

    private func preferredColorScheme(for preference: String) -> ColorScheme? {
        switch preference {
        case "Light": return .light
        case "Dark": return .dark
        default: return nil
        }
    }
}

public extension View {
    func vrajaTheme(_ preference: String) -> some View {
        modifier(VrajaThemeModifier(themePreference: preference))
    }
}
