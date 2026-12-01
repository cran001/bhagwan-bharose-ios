import XCTest
@testable import BhagwanBharose

final class EkadashiNamingStrategyTests: XCTestCase {
    func testGoldenEkadashiNamesPresentOnExpectedDates() {
        let calculator = DrikPanchangaCalculator()
        let kolkata = Location(latitude: 22.5726, longitude: 88.3639, timezone: "Asia/Kolkata")
        let istZone = TimeZone(identifier: "Asia/Kolkata")!
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = istZone

        let testCases: [(year: Int, month: Int, day: Int, expected: String)] = [
            (2023, 1, 2, "Putrada Ekadashi"),
            (2023, 2, 16, "Vijaya Ekadashi"),
            (2023, 3, 18, "Papmochani Ekadashi"),
            (2023, 4, 16, "Varuthini Ekadashi"),
            (2023, 6, 14, "Yogini Ekadashi"),
            (2023, 7, 29, "Padmini Ekadashi"),
            (2023, 9, 10, "Indira Ekadashi"),
            (2023, 11, 23, "Mokshada Ekadashi"),
            (2024, 1, 7, "Sat-tila Ekadashi")
        ]

        for testCase in testCases {
            let events = calculator.calculateMonth(year: testCase.year, month: testCase.month, location: kolkata)
                .filter { $0.eventType == "Ekadashi" }

            let match = events.first { event in
                let d = Date(timeIntervalSince1970: Double(event.dateMillis) / 1000.0)
                let comps = cal.dateComponents([.year, .month, .day], from: d)
                return comps.year == testCase.year && comps.month == testCase.month && comps.day == testCase.day
            }
            XCTAssertEqual(match?.eventName, testCase.expected, "Mismatch for \(testCase.year)-\(testCase.month)-\(testCase.day)")
        }
    }

    func testAdhikMaasEkadashiNaming() {
        let strategy = EkadashiNamingStrategy()
        XCTAssertEqual(strategy.nameFor(siderealSunLongitude: 100.0, paksha: "Shukla", isAdhikMaas: true), "Padmini")
        XCTAssertEqual(strategy.nameFor(siderealSunLongitude: 100.0, paksha: "Krishna", isAdhikMaas: true), "Parama")
    }
}
