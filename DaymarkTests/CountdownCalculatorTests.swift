import XCTest
@testable import Daymark

@MainActor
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

    func testInclusiveConventionCountsFirstDayForPastEvents() {
        let now = date(year: 2026, month: 7, day: 2, hour: 14)
        let target = date(year: 2026, month: 6, day: 20, hour: 9)

        let status = CountdownCalculator.status(
            for: target,
            now: now,
            calendar: calendar,
            convention: .inclusive
        )

        XCTAssertEqual(status, .past(daysElapsed: 13))
    }

    func testPresentationFormatsWeeksAndDays() {
        let now = date(year: 2026, month: 7, day: 2, hour: 14)
        let target = date(year: 2026, month: 7, day: 17, hour: 9)

        let presentation = CountdownCalculator.presentation(
            for: target,
            now: now,
            calendar: calendar,
            displayStyle: .weeksDays
        )

        XCTAssertEqual(presentation.status, .future(daysRemaining: 15))
        XCTAssertEqual(presentation.valueText, "2 周 1 天")
        XCTAssertEqual(presentation.statusText, "还有 2 周 1 天")
    }

    func testPresentationFormatsYearsMonthsDays() {
        let now = date(year: 2026, month: 7, day: 3, hour: 14)
        let target = date(year: 2023, month: 6, day: 10, hour: 9)

        let presentation = CountdownCalculator.presentation(
            for: target,
            now: now,
            calendar: calendar,
            displayStyle: .yearsMonthsDays
        )

        XCTAssertEqual(presentation.status, .past(daysElapsed: 1119))
        XCTAssertEqual(presentation.valueText, "3 年 0 月 23 日")
        XCTAssertEqual(presentation.statusText, "已过去 3 年 0 月 23 日")
    }

    func testDaylightSavingBoundaryUsesCalendarDays() {
        let now = date(year: 2026, month: 3, day: 7, hour: 12)
        let target = date(year: 2026, month: 3, day: 9, hour: 12)

        let status = CountdownCalculator.status(for: target, now: now, calendar: calendar)

        XCTAssertEqual(status, .future(daysRemaining: 2))
    }

    func testTrashExpiresAfterSevenDays() {
        let deletedAt = date(year: 2026, month: 7, day: 2, hour: 10)
        let beforeExpiration = calendar.date(byAdding: .day, value: 6, to: deletedAt)!
        let expiration = calendar.date(byAdding: .day, value: 7, to: deletedAt)!

        XCTAssertFalse(
            CountdownEvent.isTrashExpired(
                deletedAt: deletedAt,
                now: beforeExpiration,
                calendar: calendar
            )
        )
        XCTAssertTrue(
            CountdownEvent.isTrashExpired(
                deletedAt: deletedAt,
                now: expiration,
                calendar: calendar
            )
        )
    }

    func testTrashDaysRemainingRoundsUp() {
        let deletedAt = date(year: 2026, month: 7, day: 2, hour: 10)
        let twentyFiveHoursRemaining = calendar.date(
            byAdding: DateComponents(day: 5, hour: 23),
            to: deletedAt
        )!
        let expiration = calendar.date(byAdding: .day, value: 7, to: deletedAt)!

        XCTAssertEqual(
            CountdownEvent.trashDaysRemaining(
                deletedAt: deletedAt,
                now: twentyFiveHoursRemaining,
                calendar: calendar
            ),
            2
        )
        XCTAssertEqual(
            CountdownEvent.trashDaysRemaining(
                deletedAt: deletedAt,
                now: expiration,
                calendar: calendar
            ),
            0
        )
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
