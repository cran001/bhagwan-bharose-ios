import Foundation

public struct LunarPhaseCalculator: Sendable {
    private let calculator: DrikPanchangaCalculator

    public init(calculator: DrikPanchangaCalculator = DrikPanchangaCalculator()) {
        self.calculator = calculator
    }

    public func tithiAtJulianDay(
        _ julianDay: Double,
        latitude: Double? = nil,
        longitude: Double? = nil
    ) -> DrikPanchangaCalculator.TithiInfo {
        calculator.calculateTithi(jd: julianDay, lat: latitude, lon: longitude)
    }
}
