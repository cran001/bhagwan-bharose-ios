import XCTest
@testable import BhagwanBharose

final class CalendarWidgetLayoutPolicyTests: XCTestCase {
    private func assertMandatoryRows(_ plan: CalendarWidgetLayoutPolicy.Plan, label: String) {
        XCTAssertTrue(plan.mandatoryRowsFit, "\(label) must fit four mandatory rows")
        XCTAssertGreaterThanOrEqual(plan.totalRowBudget, CalendarWidgetLayoutPolicy.mandatoryRows)
    }

    func testMinimum140x80FitsFourMandatoryRowsWithTightPadding() {
        let plan = CalendarWidgetLayoutPolicy.plan(heightDp: 80, widthDp: 140)
        assertMandatoryRows(plan, label: "140x80")
        XCTAssertEqual(plan.paddingDp, 6, accuracy: 0.01)
        XCTAssertEqual(plan.bodySp, 12, accuracy: 0.01)
        XCTAssertEqual(plan.titleSp, 12, accuracy: 0.01)
        XCTAssertEqual(plan.optionalRows, 0)
        XCTAssertFalse(plan.choghadiyaWindow)
        XCTAssertFalse(plan.eventHeadline)
    }

    func test3x1At300x107FitsMandatoryRowsAtNormalSizes() {
        let plan = CalendarWidgetLayoutPolicy.plan(heightDp: 107, widthDp: 300)
        assertMandatoryRows(plan, label: "300x107")
        XCTAssertEqual(plan.paddingDp, 12, accuracy: 0.01)
        XCTAssertEqual(plan.titleSp, 14, accuracy: 0.01)
        XCTAssertEqual(plan.optionalRows, 0)
    }

    func test3x2At300x227AddsChoghadiyaWindowAndEventHeadline() {
        let plan = CalendarWidgetLayoutPolicy.plan(heightDp: 227, widthDp: 300)
        assertMandatoryRows(plan, label: "300x227")
        XCTAssertGreaterThan(plan.optionalRows, 0)
        XCTAssertTrue(plan.choghadiyaWindow)
        XCTAssertTrue(plan.eventHeadline)
        XCTAssertEqual(plan.totalRowBudget, CalendarWidgetLayoutPolicy.mandatoryRows + plan.optionalRows)
    }

    func testTaller300x347GrantsEveryOptionalRow() {
        let plan = CalendarWidgetLayoutPolicy.plan(heightDp: 347, widthDp: 300)
        assertMandatoryRows(plan, label: "300x347")
        XCTAssertTrue(plan.choghadiyaWindow)
        XCTAssertTrue(plan.eventHeadline)
        XCTAssertTrue(plan.tithiEnd)
        XCTAssertTrue(plan.nakshatra)
        XCTAssertTrue(plan.yogaKarana)
        XCTAssertTrue(plan.sunTimes)
        XCTAssertTrue(plan.kala)
    }

    func testNarrowWidgetsNeverTakeChoghadiyaWindowRow() {
        let narrowTall = CalendarWidgetLayoutPolicy.plan(heightDp: 347, widthDp: 140)
        assertMandatoryRows(narrowTall, label: "140x347")
        XCTAssertFalse(narrowTall.choghadiyaWindow)
        XCTAssertTrue(narrowTall.eventHeadline)
    }
}
