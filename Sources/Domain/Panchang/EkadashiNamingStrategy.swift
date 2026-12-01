import Foundation

public struct EkadashiNamingStrategy: Sendable {
    private let calculator: DrikPanchangaCalculator

    public init(calculator: DrikPanchangaCalculator = DrikPanchangaCalculator()) {
        self.calculator = calculator
    }

    public func nameFor(siderealSunLongitude: Double, paksha: String, isAdhikMaas: Bool = false) -> String {
        calculator.getEkadashiName(siderealSunLong: siderealSunLongitude, paksha: paksha, isAdhikMaas: isAdhikMaas)
    }
}
