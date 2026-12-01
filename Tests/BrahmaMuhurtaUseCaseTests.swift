import XCTest
@testable import BhagwanBharose

final class BrahmaMuhurtaUseCaseTests: XCTestCase {
    func testMumbaiJune21SunriseGivesExpectedWindow() {
        let window = BrahmaMuhurtaUseCase.windowForSunrise(hour: 5, minute: 55)
        XCTAssertEqual(window, BrahmaMuhurtaWindow(startHour: 4, startMinute: 19, endHour: 5, endMinute: 7))
    }

    func testMumbaiDecember21SunriseGivesExpectedWindow() {
        let window = BrahmaMuhurtaUseCase.windowForSunrise(hour: 7, minute: 10)
        XCTAssertEqual(window, BrahmaMuhurtaWindow(startHour: 5, startMinute: 34, endHour: 6, endMinute: 22))
    }

    func testSameDaySunriseIsCached() async {
        let provider = CountingSunriseProvider(hour: 5, minute: 55)
        let useCase = BrahmaMuhurtaUseCase(sunriseProvider: provider)

        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        let date = cal.date(from: DateComponents(year: 2026, month: 6, day: 21))!

        let first = await useCase.getWindow(for: date, in: cal.timeZone)
        let second = await useCase.getWindow(for: date, in: cal.timeZone)

        let calls = await provider.callCount
        XCTAssertEqual(calls, 1)
        XCTAssertEqual(first, second)
    }

    func testMissingLocationReturnsNil() async {
        let provider = NilSunriseProvider()
        let useCase = BrahmaMuhurtaUseCase(sunriseProvider: provider)
        let result = await useCase.getWindow()
        XCTAssertNil(result)
    }
}

private actor CountingSunriseProvider: SunriseProviding {
    private(set) var callCount: Int = 0
    private let hour: Int
    private let minute: Int

    init(hour: Int, minute: Int) {
        self.hour = hour
        self.minute = minute
    }

    func getSunriseHourMinute(year: Int, month: Int, day: Int) async -> (hour: Int, minute: Int)? {
        callCount += 1
        return (hour, minute)
    }
}

private struct NilSunriseProvider: SunriseProviding {
    func getSunriseHourMinute(year: Int, month: Int, day: Int) async -> (hour: Int, minute: Int)? {
        nil
    }
}
