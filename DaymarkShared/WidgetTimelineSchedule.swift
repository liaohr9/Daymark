import Foundation

enum WidgetTimelineSchedule {
    static let defaultFutureEntryCount = 60
    static let refreshHour = 0
    static let refreshMinute = 1

    static func dailyEntryDates(
        startingAt now: Date = Date(),
        futureEntryCount: Int = defaultFutureEntryCount,
        calendar: Calendar = .current
    ) -> [Date] {
        guard futureEntryCount > 0 else { return [now] }

        var dates = [now]
        var searchStart = now

        for _ in 0..<futureEntryCount {
            guard let nextDate = calendar.nextDate(
                after: searchStart,
                matching: DateComponents(hour: refreshHour, minute: refreshMinute),
                matchingPolicy: .nextTime,
                repeatedTimePolicy: .first,
                direction: .forward
            ) else {
                break
            }

            dates.append(nextDate)
            searchStart = nextDate.addingTimeInterval(60)
        }

        return dates
    }
}
