import XCTest
@testable import Daymark

@MainActor
final class WidgetTimelineScheduleTests: XCTestCase {
    private var calendar: Calendar!

    override func setUp() {
        super.setUp()
        calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Shanghai")!
    }

    func testDailyEntryDatesIncludeNowAndRequestedFutureEntries() {
        let now = date(year: 2026, month: 7, day: 4, hour: 12, minute: 30)

        let dates = WidgetTimelineSchedule.dailyEntryDates(
            startingAt: now,
            futureEntryCount: 3,
            calendar: calendar
        )

        XCTAssertEqual(dates.count, 4)
        XCTAssertEqual(dates.first, now)
        XCTAssertEqual(dates[1], date(year: 2026, month: 7, day: 5, hour: 0, minute: 1))
        XCTAssertEqual(dates[2], date(year: 2026, month: 7, day: 6, hour: 0, minute: 1))
        XCTAssertEqual(dates[3], date(year: 2026, month: 7, day: 7, hour: 0, minute: 1))
    }

    func testDailyEntryDatesCanUseSameDayRefreshBeforeMidnightMinute() {
        let now = date(year: 2026, month: 7, day: 4, hour: 0, minute: 0)

        let dates = WidgetTimelineSchedule.dailyEntryDates(
            startingAt: now,
            futureEntryCount: 1,
            calendar: calendar
        )

        XCTAssertEqual(dates.count, 2)
        XCTAssertEqual(dates[1], date(year: 2026, month: 7, day: 4, hour: 0, minute: 1))
    }

    func testDailyEntryDatesReturnNowWhenFutureEntryCountIsZero() {
        let now = date(year: 2026, month: 7, day: 4, hour: 12, minute: 30)

        let dates = WidgetTimelineSchedule.dailyEntryDates(
            startingAt: now,
            futureEntryCount: 0,
            calendar: calendar
        )

        XCTAssertEqual(dates, [now])
    }

    func testDailyEntryDatesAreStrictlyIncreasing() {
        let now = date(year: 2026, month: 7, day: 4, hour: 23, minute: 59)

        let dates = WidgetTimelineSchedule.dailyEntryDates(
            startingAt: now,
            futureEntryCount: 5,
            calendar: calendar
        )

        XCTAssertEqual(dates, dates.sorted())
        XCTAssertEqual(Set(dates).count, dates.count)
    }

    private func date(
        year: Int,
        month: Int,
        day: Int,
        hour: Int,
        minute: Int
    ) -> Date {
        var components = DateComponents()
        components.calendar = calendar
        components.timeZone = calendar.timeZone
        components.year = year
        components.month = month
        components.day = day
        components.hour = hour
        components.minute = minute
        components.second = 0
        return calendar.date(from: components)!
    }
}
