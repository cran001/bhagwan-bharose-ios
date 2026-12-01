import XCTest
@testable import BhagwanBharose

final class DrikPanchangaCalculatorTests: XCTestCase {
    func testDailyPanchangSnapshotProducesValidElements() {
        let calculator = DrikPanchangaCalculator()
        let snapshot = calculator.calculateDailyPanchang(
            year: 2026,
            month: 9,
            day: 7,
            latitude: 27.5833,
            longitude: 77.7000
        )

        XCTAssertEqual(snapshot.date, "2026-09-07")
        XCTAssertEqual(snapshot.polarCondition, .normal)
        XCTAssertFalse(snapshot.isExtremeLatitude)
        XCTAssertTrue((0..<30).contains(snapshot.tithi.index))
        XCTAssertTrue((0..<27).contains(snapshot.nakshatra.index))
        XCTAssertTrue((0..<27).contains(snapshot.yoga.index))
        XCTAssertTrue((0..<60).contains(snapshot.karana.index))
        XCTAssertGreaterThan(snapshot.sunsetMillis, snapshot.sunriseMillis)
        XCTAssertGreaterThan(snapshot.rahuKaalEnd, snapshot.rahuKaalStart)
        XCTAssertGreaterThan(snapshot.abhijitEnd, snapshot.abhijitStart)
    }

    func testAbhijitMuhurtaCenteredOnMidday() {
        let calculator = DrikPanchangaCalculator()
        let (startUtc, endUtc) = calculator.computeAbhijitMuhurta(
            year: 2026,
            month: 3,
            day: 21,
            latitude: 27.5833,
            longitude: 77.7000
        )
        XCTAssertGreaterThan(endUtc, startUtc)
        // Roughly 48 minutes (0.8 hours) on equinox
        XCTAssertEqual(endUtc - startUtc, 0.8, accuracy: 0.05)
    }

    func testAdhikMaasDetectedIn2023Shravana() {
        let calculator = DrikPanchangaCalculator()
        // July 29, 2023 fell during Adhik Shravana
        let jd = DrikPanchangaCalculator.gregorianToJulian(year: 2023, month: 7, day: 29)
        let lunarMonth = calculator.calculateLunarMonthInfo(jd: jd)
        XCTAssertTrue(lunarMonth.isAdhik)
        XCTAssertTrue(lunarMonth.name.hasPrefix("Adhik"))
    }
}
