import Foundation

public enum KalaType: String, Sendable, CaseIterable {
    case rahuKaal = "Rahu Kaal"
    case yamaganda = "Yamaganda"
    case gulika = "Gulika"
    case abhijit = "Abhijit Muhurta"

    public var displayName: String { rawValue }

    public var colorHex: String {
        switch self {
        case .rahuKaal: return "#E85D24"
        case .yamaganda, .gulika: return "#BA7517"
        case .abhijit: return "#1D9E75"
        }
    }

    public var isInauspicious: Bool {
        self != .abhijit
    }
}

public struct KalaWindow: Sendable, Equatable {
    public let type: KalaType
    public let startUtcHours: Double
    public let endUtcHours: Double
    public let startMillis: Int64
    public let endMillis: Int64
    public let isActive: Bool
    public let canDo: [String]
    public let cannotDo: [String]

    public init(
        type: KalaType,
        startUtcHours: Double,
        endUtcHours: Double,
        startMillis: Int64,
        endMillis: Int64,
        isActive: Bool,
        canDo: [String],
        cannotDo: [String]
    ) {
        self.type = type
        self.startUtcHours = startUtcHours
        self.endUtcHours = endUtcHours
        self.startMillis = startMillis
        self.endMillis = endMillis
        self.isActive = isActive
        self.canDo = canDo
        self.cannotDo = cannotDo
    }
}
