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

    func testLargeWidgetEventsUseDefaultFirstThenUpcomingEvents() {
        let defaultEventID = UUID(uuidString: "11111111-1111-1111-1111-111111111111")!
        let soonEventID = UUID(uuidString: "22222222-2222-2222-2222-222222222222")!
        let laterEventID = UUID(uuidString: "33333333-3333-3333-3333-333333333333")!
        let snapshot = WidgetSnapshot(
            generatedAt: date(year: 2026, month: 7, day: 4, hour: 12, minute: 0),
            defaultEventID: defaultEventID,
            events: [
                widgetEvent(id: laterEventID, title: "Later", day: 20),
                widgetEvent(id: soonEventID, title: "Soon", day: 8),
                widgetEvent(id: defaultEventID, title: "Default", day: 30)
            ]
        )

        let events = snapshot.eventsForLargeWidget(matching: nil, limit: 3)

        XCTAssertEqual(events.map(\.id), [defaultEventID, soonEventID, laterEventID])
    }

    func testLargeWidgetEventsUseSelectedFirst() {
        let selectedEventID = UUID(uuidString: "44444444-4444-4444-4444-444444444444")!
        let soonEventID = UUID(uuidString: "55555555-5555-5555-5555-555555555555")!
        let snapshot = WidgetSnapshot(
            generatedAt: date(year: 2026, month: 7, day: 4, hour: 12, minute: 0),
            defaultEventID: nil,
            events: [
                widgetEvent(id: soonEventID, title: "Soon", day: 8),
                widgetEvent(id: selectedEventID, title: "Selected", day: 30)
            ]
        )

        let events = snapshot.eventsForLargeWidget(matching: selectedEventID, limit: 2)

        XCTAssertEqual(events.map(\.id), [selectedEventID, soonEventID])
    }

    func testLargeWidgetEventsFilterArchivedAndRespectLimit() {
        let activeOneID = UUID(uuidString: "66666666-6666-6666-6666-666666666666")!
        let activeTwoID = UUID(uuidString: "77777777-7777-7777-7777-777777777777")!
        let archivedID = UUID(uuidString: "88888888-8888-8888-8888-888888888888")!
        let snapshot = WidgetSnapshot(
            generatedAt: date(year: 2026, month: 7, day: 4, hour: 12, minute: 0),
            defaultEventID: nil,
            events: [
                widgetEvent(id: archivedID, title: "Archived", day: 1, isArchived: true),
                widgetEvent(id: activeOneID, title: "Active One", day: 2),
                widgetEvent(id: activeTwoID, title: "Active Two", day: 3)
            ]
        )

        let events = snapshot.eventsForLargeWidget(matching: nil, limit: 1)

        XCTAssertEqual(events.map(\.id), [activeOneID])
    }

    func testWidgetSnapshotStoreDefaultsToLocalFallbackPath() {
        let store = WidgetSnapshotStore()
        let snapshotURL = store.snapshotURL()

        XCTAssertFalse(WidgetSnapshotStore.usesAppGroupSnapshotStore)
        XCTAssertTrue(snapshotURL.path.contains("/Library/Application Support/Daymark/WidgetSnapshot/"))
        XCTAssertFalse(snapshotURL.path.contains(DaymarkSharedConstants.appGroupIdentifier))
        XCTAssertEqual(snapshotURL.lastPathComponent, DaymarkSharedConstants.widgetSnapshotFileName)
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

    private func widgetEvent(
        id: UUID,
        title: String,
        day: Int,
        isArchived: Bool = false
    ) -> WidgetEventSnapshot {
        WidgetEventSnapshot(
            id: id,
            title: title,
            targetDate: date(year: 2026, month: 7, day: day, hour: 9, minute: 0),
            calendarMode: .startOfDay,
            dayCountConvention: .zeroBased,
            displayStyle: .days,
            accentName: "blue",
            symbolName: "calendar",
            isArchived: isArchived
        )
    }
}
