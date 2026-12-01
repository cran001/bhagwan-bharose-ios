import Foundation

public struct MuhurtaCalculator: Sendable {
    private let calculator: DrikPanchangaCalculator

    public init(calculator: DrikPanchangaCalculator = DrikPanchangaCalculator()) {
        self.calculator = calculator
    }

    public func abhijitMuhurta(
        year: Int,
        month: Int,
        day: Int,
        latitude: Double,
        longitude: Double
    ) -> (Double, Double) {
        calculator.computeAbhijitMuhurta(year: year, month: month, day: day, latitude: latitude, longitude: longitude)
    }
}
