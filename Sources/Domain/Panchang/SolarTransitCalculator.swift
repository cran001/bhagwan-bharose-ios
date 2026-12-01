import Foundation

public struct SolarTransitCalculator: Sendable {
    private let calculator: DrikPanchangaCalculator

    public init(calculator: DrikPanchangaCalculator = DrikPanchangaCalculator()) {
        self.calculator = calculator
    }

    public func sunriseUtcHoursAtJulianDay(_ julianDay: Double, latitude: Double, longitude: Double) -> Double {
        calculator.calculateSunrise(jd: julianDay, latitude: latitude, longitude: longitude)
    }

    public func sunsetUtcHoursAtJulianDay(_ julianDay: Double, latitude: Double, longitude: Double) -> Double {
        DrikPanchangaCalculator.calculateSunset(jd: julianDay, latitude: latitude, longitude: longitude)
    }
}
