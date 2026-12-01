import XCTest
@testable import BhagwanBharose

final class ChoghadiyaTests: XCTestCase {
    private let calculator = DrikPanchangaCalculator()
    private let vrindavanLat = 27.5833
    private let vrindavanLon = 77.7000

    func testNormalDayYieldsSixteenContiguousPeriodsSplitEightDayEightNight() {
        let periods = calculator.calculateChoghadiya(year: 2026, month: 9, day: 7, latitude: vrindavanLat, longitude: vrindavanLon)

        XCTAssertEqual(periods.count, 16)
        XCTAssertEqual(periods.filter { $0.isDay }.count, 8)
        XCTAssertEqual(periods.filter { !$0.isDay }.count, 8)
        XCTAssertTrue(periods.prefix(8).allSatisfy { $0.isDay })
        XCTAssertTrue(periods.dropFirst(8).allSatisfy { !$0.isDay })

        for i in 0..<(periods.count - 1) {
            XCTAssertGreaterThan(periods[i].endMillis, periods[i].startMillis)
            XCTAssertEqual(periods[i].endMillis, periods[i + 1].startMillis)
        }
    }

    func testEveryPeriodCarriesTraditionalNameAndClassification() {
        let periods = calculator.calculateChoghadiya(year: 2026, month: 9, day: 7, latitude: vrindavanLat, longitude: vrindavanLon)
        let known: Set<String> = ["Amrit", "Shubh", "Labh", "Char", "Udveg", "Rog", "Kaal"]

        for period in periods {
            XCTAssertTrue(known.contains(period.name))
        }
        XCTAssertEqual(Set(periods.filter { $0.isDay }.map(\.name)), known)
        XCTAssertEqual(Set(periods.filter { !$0.isDay }.map(\.name)), known)
        XCTAssertEqual(periods.first { $0.name == "Amrit" }?.quality, .auspicious)
        XCTAssertEqual(periods.first { $0.name == "Kaal" }?.quality, .inauspicious)
        XCTAssertEqual(periods.first { $0.name == "Char" }?.quality, .neutral)
    }

    func testDayPeriodsStartAtSunriseAndNightPeriodsEndAtNextSunrise() {
        let panchang = calculator.calculateDailyPanchang(year: 2026, month: 9, day: 7, latitude: vrindavanLat, longitude: vrindavanLon)
        let periods = calculator.calculateChoghadiya(year: 2026, month: 9, day: 7, latitude: vrindavanLat, longitude: vrindavanLon)
        let tolerance: Int64 = 60_000

        XCTAssertLessThan(abs(periods.first!.startMillis - panchang.sunriseMillis), tolerance)
        let lastDay = periods.last { $0.isDay }!
        XCTAssertLessThan(abs(lastDay.endMillis - panchang.sunsetMillis), tolerance)

        let nextSunrise = calculator.calculateDailyPanchang(year: 2026, month: 9, day: 8, latitude: vrindavanLat, longitude: vrindavanLon).sunriseMillis
        XCTAssertLessThan(abs(periods.last!.endMillis - nextSunrise), tolerance)
    }

    func testWeekdayChangesOpeningPeriod() {
        let names = (7...13).map { day in
            calculator.calculateChoghadiya(year: 2026, month: 9, day: day, latitude: vrindavanLat, longitude: vrindavanLon).first!.name
        }
        XCTAssertEqual(Set(names).count, 7)
    }

    func testCurrentChoghadiyaResolvesInstantAndRemaining() {
        let periods = calculator.calculateChoghadiya(year: 2026, month: 9, day: 7, latitude: vrindavanLat, longitude: vrindavanLon)
        let target = periods[3]
        let instant = target.startMillis + (target.endMillis - target.startMillis) / 2

        let resolved = calculator.currentChoghadiya(
            nowMillis: instant,
            year: 2026,
            month: 9,
            day: 7,
            latitude: vrindavanLat,
            longitude: vrindavanLon
        )

        XCTAssertNotNil(resolved)
        XCTAssertEqual(resolved?.name, target.name)
        XCTAssertEqual(resolved?.remainingMillis(nowMillis: instant), target.endMillis - instant)
        XCTAssertEqual(resolved?.remainingMillis(nowMillis: target.endMillis + 5_000), 0)
    }

    func testPolarDayAndPolarNightYieldEmptyPeriods() {
        let polarDay = calculator.calculateChoghadiya(year: 2026, month: 6, day: 21, latitude: 78.22, longitude: 15.65)
        let polarNight = calculator.calculateChoghadiya(year: 2026, month: 12, day: 21, latitude: 78.22, longitude: 15.65)
        XCTAssertTrue(polarDay.isEmpty)
        XCTAssertTrue(polarNight.isEmpty)
    }

    func testSouthernAndWesternHemisphereLocationsProduceOrderedPeriods() {
        let sydney = calculator.calculateChoghadiya(year: 2026, month: 9, day: 7, latitude: -33.8688, longitude: 151.2093)
        let newYork = calculator.calculateChoghadiya(year: 2026, month: 9, day: 7, latitude: 40.7128, longitude: -74.0060)

        XCTAssertEqual(sydney.count, 16)
        XCTAssertEqual(newYork.count, 16)
        for periods in [sydney, newYork] {
            for i in 0..<(periods.count - 1) {
                XCTAssertGreaterThan(periods[i].endMillis, periods[i].startMillis)
                XCTAssertEqual(periods[i].endMillis, periods[i + 1].startMillis)
            }
        }
    }
}
