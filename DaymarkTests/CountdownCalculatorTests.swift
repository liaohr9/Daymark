import XCTest
@testable import Daymark

final class CountdownCalculatorTests: XCTestCase {
    private var calendar: Calendar!

    override func setUp() {
        super.setUp()
        calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Los_Angeles")!
    }

    func testFutureEventUsesCalendarDayDifference() {
        let now = date(year: 2026, month: 7, day: 2, hour: 14)
        let target = date(year: 2026, month: 7, day: 10, hour: 9)

        let status = CountdownCalculator.status(for: target, now: now, calendar: calendar)

        XCTAssertEqual(status, .future(daysRemaining: 8))
    }

    func testPastEventUsesAbsoluteElapsedDays() {
        let now = date(year: 2026, month: 7, day: 2, hour: 14)
        let target = date(year: 2026, month: 6, day: 20, hour: 9)

        let status = CountdownCalculator.status(for: target, now: now, calendar: calendar)

        XCTAssertEqual(status, .past(daysElapsed: 12))
    }

    func testSameDayStartOfDayModeReturnsToday() {
        let now = date(year: 2026, month: 7, day: 2, hour: 14)
        let target = date(year: 2026, month: 7, day: 2, hour: 23)

        let status = CountdownCalculator.status(
            for: target,
            now: now,
            calendar: calendar,
            mode: .startOfDay
        )

        XCTAssertEqual(status, .today)
    }

    func testSameDayExactTimeCanReturnZeroDayFuture() {
        let now = date(year: 2026, month: 7, day: 2, hour: 14)
        let target = date(year: 2026, month: 7, day: 2, hour: 23)

        let status = CountdownCalculator.status(
            for: target,
            now: now,
            calendar: calendar,
            mode: .exactTime
        )

        XCTAssertEqual(status, .future(daysRemaining: 0))
    }

    func testInclusiveConventionCountsTodayForFutureEvents() {
        let now = date(year: 2026, month: 7, day: 2, hour: 14)
        let target = date(year: 2026, month: 7, day: 10, hour: 9)

        let status = CountdownCalculator.status(
            for: target,
            now: now,
            calendar: calendar,
            convention: .inclusive
        )

        XCTAssertEqual(status, .future(daysRemaining: 9))
    }

    func testDaylightSavingBoundaryUsesCalendarDays() {
        let now = date(year: 2026, month: 3, day: 7, hour: 12)
        let target = date(year: 2026, month: 3, day: 9, hour: 12)

        let status = CountdownCalculator.status(for: target, now: now, calendar: calendar)

        XCTAssertEqual(status, .future(daysRemaining: 2))
    }

    private func date(year: Int, month: Int, day: Int, hour: Int) -> Date {
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        components.hour = hour
        components.minute = 0
        components.second = 0
        return calendar.date(from: components)!
    }
}
