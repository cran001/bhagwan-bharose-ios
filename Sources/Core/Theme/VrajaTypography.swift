import SwiftUI

public enum VrajaTypography {
    public static let displayLarge = Font.system(size: 52, weight: .bold, design: .rounded)
    public static let displayMedium = Font.system(size: 42, weight: .bold, design: .rounded)
    public static let displaySmall = Font.system(size: 36, weight: .bold, design: .rounded)

    public static let headlineLarge = Font.system(size: 32, weight: .bold, design: .rounded)
    public static let headlineMedium = Font.system(size: 28, weight: .bold, design: .rounded)
    public static let headlineSmall = Font.system(size: 24, weight: .semibold, design: .rounded)

    public static let titleLarge = Font.system(size: 22, weight: .medium, design: .rounded)
    public static let titleMedium = Font.system(size: 18, weight: .medium, design: .rounded)
    public static let titleSmall = Font.system(size: 15, weight: .semibold, design: .default)

    public static let bodyLarge = Font.system(size: 16, weight: .regular, design: .default)
    public static let bodyMedium = Font.system(size: 14, weight: .regular, design: .default)
    public static let bodySmall = Font.system(size: 13, weight: .regular, design: .default)

    public static let labelLarge = Font.system(size: 15, weight: .medium, design: .default)
    public static let labelMedium = Font.system(size: 12, weight: .medium, design: .default)
    public static let labelSmall = Font.system(size: 11, weight: .medium, design: .default)

    public static func sanskrit(size: CGFloat = 20) -> Font {
        Font.system(size: size, weight: .regular, design: .serif)
    }

    public static func transliteration(size: CGFloat = 15) -> Font {
        Font.system(size: size, weight: .regular, design: .serif).italic()
    }
}
