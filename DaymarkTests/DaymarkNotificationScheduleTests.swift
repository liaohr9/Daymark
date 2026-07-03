import XCTest
@testable import Daymark

@MainActor
final class DaymarkNotificationScheduleTests: XCTestCase {
    private var calendar: Calendar!

    override func setUp() {
        super.setUp()
        calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Shanghai")!
    }

    func testDailyScheduleUsesHourAndMinuteOnly() {
        let event = event(
            frequency: .daily,
            hour: 8,
            minute: 30
        )

        let schedule = DaymarkNotificationSchedule(event: event)
        let components = schedule.dateComponents(calendar: calendar)

        XCTAssertEqual(components.hour, 8)
        XCTAssertEqual(components.minute, 30)
        XCTAssertNil(components.weekday)
        XCTAssertNil(components.month)
        XCTAssertNil(components.day)
    }

    func testWeeklyScheduleIncludesSelectedWeekday() {
        let event = event(
            frequency: .weekly,
            hour: 21,
            minute: 15,
            weekday: .friday
        )

        let schedule = DaymarkNotificationSchedule(event: event)
        let components = schedule.dateComponents(calendar: calendar)

        XCTAssertEqual(components.weekday, CountdownNotificationWeekday.friday.rawValue)
        XCTAssertEqual(components.hour, 21)
        XCTAssertEqual(components.minute, 15)
    }

    func testYearlyScheduleUsesTargetMonthAndDay() {
        let event = event(
            targetDate: date(year: 2026, month: 12, day: 24),
            frequency: .yearly,
            hour: 7,
            minute: 45
        )

        let schedule = DaymarkNotificationSchedule(event: event)
        let components = schedule.dateComponents(calendar: calendar)

        XCTAssertEqual(components.month, 12)
        XCTAssertEqual(components.day, 24)
        XCTAssertEqual(components.hour, 7)
        XCTAssertEqual(components.minute, 45)
    }

    func testSchedulesExcludeDisabledArchivedAndTrashEvents() {
        let active = event(title: "Active")
        let disabled = event(title: "Disabled", notificationEnabled: false)
        let archived = event(title: "Archived", isArchived: true)
        let trash = event(title: "Trash", deletedAt: date(year: 2026, month: 7, day: 4))

        let schedules = DaymarkNotificationScheduler.schedules(
            for: [active, disabled, archived, trash]
        )

        XCTAssertEqual(schedules.map(\.eventID), [active.id])
    }

    func testScheduleIdentifierIsStableForEventID() {
        let eventID = UUID(uuidString: "3A7F4F73-40BC-4E2C-A02B-19A8B6C62F3D")!

        XCTAssertEqual(
            DaymarkNotificationSchedule.identifier(for: eventID),
            "daymark.event.3A7F4F73-40BC-4E2C-A02B-19A8B6C62F3D"
        )
        XCTAssertEqual(
            DaymarkNotificationSchedule.targetIdentifier(for: eventID),
            "daymark.event.3A7F4F73-40BC-4E2C-A02B-19A8B6C62F3D.target"
        )
    }

    func testScheduleClampsInvalidHourAndMinute() {
        let event = event(hour: 30, minute: -4)

        let schedule = DaymarkNotificationSchedule(event: event)

        XCTAssertEqual(schedule.hour, 23)
        XCTAssertEqual(schedule.minute, 0)
    }

    func testTargetReminderFireDateUsesLeadTimeAndNotificationTime() {
        let event = event(
            targetDate: date(year: 2026, month: 7, day: 10),
            hour: 8,
            minute: 45,
            leadTime: .threeDays
        )
        let schedule = DaymarkNotificationSchedule(event: event)

        let fireDate = schedule.targetReminderFireDate(
            now: date(year: 2026, month: 7, day: 1),
            calendar: calendar
        )

        XCTAssertEqual(fireDate, date(year: 2026, month: 7, day: 7, hour: 8, minute: 45))
    }

    func testTargetReminderFireDateReturnsNilWhenLeadTimeIsNone() {
        let schedule = DaymarkNotificationSchedule(event: event(leadTime: .none))

        XCTAssertNil(
            schedule.targetReminderFireDate(
                now: date(year: 2026, month: 7, day: 1),
                calendar: calendar
            )
        )
    }

    func testTargetReminderFireDateReturnsNilWhenFireDateHasPassed() {
        let event = event(
            targetDate: date(year: 2026, month: 7, day: 10),
            hour: 9,
            minute: 0,
            leadTime: .sevenDays
        )
        let schedule = DaymarkNotificationSchedule(event: event)

        XCTAssertNil(
            schedule.targetReminderFireDate(
                now: date(year: 2026, month: 7, day: 4),
                calendar: calendar
            )
        )
    }

    private func event(
        title: String = "Event",
        targetDate: Date? = nil,
        notificationEnabled: Bool = true,
        frequency: CountdownNotificationFrequency = .daily,
        hour: Int = 9,
        minute: Int = 0,
        weekday: CountdownNotificationWeekday = .monday,
        leadTime: CountdownNotificationLeadTime = .none,
        isArchived: Bool = false,
        deletedAt: Date? = nil
    ) -> CountdownEvent {
        CountdownEvent(
            title: title,
            targetDate: targetDate ?? date(year: 2026, month: 7, day: 10),
            notificationEnabled: notificationEnabled,
            notificationFrequency: frequency,
            notificationHour: hour,
            notificationMinute: minute,
            notificationWeekday: weekday,
            notificationLeadTime: leadTime,
            isArchived: isArchived,
            deletedAt: deletedAt
        )
    }

    private func date(year: Int, month: Int, day: Int) -> Date {
        date(year: year, month: month, day: day, hour: 9, minute: 0)
    }

    private func date(year: Int, month: Int, day: Int, hour: Int, minute: Int) -> Date {
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        components.hour = hour
        components.minute = minute
        components.second = 0
        return calendar.date(from: components)!
    }
}
