import XCTest
@testable import BhagwanBharose

final class LunarPhaseCalculatorTests: XCTestCase {
    func testSandhiBoundary_2023_01_02_Transition10To11() {
        let calculator = DrikPanchangaCalculator()
        let lunar = LunarPhaseCalculator(calculator: calculator)

        let jd1200 = DrikPanchangaCalculator.gregorianToJulian(year: 2023, month: 1, day: 2) + (12.0 - 5.5) / 24.0
        let jd2330 = DrikPanchangaCalculator.gregorianToJulian(year: 2023, month: 1, day: 2) + (23.5 - 5.5) / 24.0

        XCTAssertEqual(lunar.tithiAtJulianDay(jd1200).index, 10)
        XCTAssertEqual(lunar.tithiAtJulianDay(jd2330).index, 11)
    }

    func testSandhiBoundary_2023_01_30_To_01_31_Transition9To10() {
        let calculator = DrikPanchangaCalculator()
        let lunar = LunarPhaseCalculator(calculator: calculator)

        let jd30 = DrikPanchangaCalculator.gregorianToJulian(year: 2023, month: 1, day: 30) + (12.0 - 5.5) / 24.0
        let jd31 = DrikPanchangaCalculator.gregorianToJulian(year: 2023, month: 1, day: 31) + (12.0 - 5.5) / 24.0

        XCTAssertEqual(lunar.tithiAtJulianDay(jd30).index, 9)
        XCTAssertEqual(lunar.tithiAtJulianDay(jd31).index, 10)
    }

    func testSandhiBoundary_2023_01_21_To_01_22_Transition29To0() {
        let calculator = DrikPanchangaCalculator()
        let lunar = LunarPhaseCalculator(calculator: calculator)

        let jd21 = DrikPanchangaCalculator.gregorianToJulian(year: 2023, month: 1, day: 21) + (12.0 - 5.5) / 24.0
        let jd22 = DrikPanchangaCalculator.gregorianToJulian(year: 2023, month: 1, day: 22) + (12.0 - 5.5) / 24.0

        XCTAssertEqual(lunar.tithiAtJulianDay(jd21).index, 29)
        XCTAssertEqual(lunar.tithiAtJulianDay(jd22).index, 0)
    }
}
