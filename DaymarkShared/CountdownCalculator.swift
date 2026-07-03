import Foundation

enum CountdownStatus: Equatable {
    case future(daysRemaining: Int)
    case past(daysElapsed: Int)
    case today

    var dayCount: Int {
        switch self {
        case .future(let daysRemaining):
            daysRemaining
        case .past(let daysElapsed):
            daysElapsed
        case .today:
            0
        }
    }

    var label: String {
        switch self {
        case .future:
            "还有"
        case .past:
            "已过"
        case .today:
            "就是今天"
        }
    }

    var accessibilityText: String {
        switch self {
        case .future(let daysRemaining):
            "还有 \(daysRemaining) 天"
        case .past(let daysElapsed):
            "已经过去 \(daysElapsed) 天"
        case .today:
            "就是今天"
        }
    }
}

struct CountdownPresentation: Equatable {
    let status: CountdownStatus
    let valueText: String

    var statusText: String {
        switch status {
        case .future:
            "还有 \(valueText)"
        case .past:
            "已过去 \(valueText)"
        case .today:
            "就是今天"
        }
    }

    var accessibilityText: String {
        statusText
    }
}

struct CountdownCalculator {
    static func status(
        for targetDate: Date,
        now: Date = Date(),
        calendar: Calendar = .current,
        mode: CountdownCalendarMode = .startOfDay,
        convention: DayCountConvention = .zeroBased
    ) -> CountdownStatus {
        let dayDelta = calendarDayDelta(from: now, to: targetDate, calendar: calendar)

        if dayDelta > 0 {
            return .future(daysRemaining: adjustedDayCount(abs(dayDelta), convention: convention))
        }

        if dayDelta < 0 {
            return .past(daysElapsed: adjustedDayCount(abs(dayDelta), convention: convention))
        }

        switch mode {
        case .startOfDay:
            return .today
        case .exactTime:
            if targetDate > now {
                return .future(daysRemaining: adjustedDayCount(0, convention: convention))
            }
            if targetDate < now {
                return .past(daysElapsed: adjustedDayCount(0, convention: convention))
            }
            return .today
        }
    }

    static func presentation(
        for targetDate: Date,
        now: Date = Date(),
        calendar: Calendar = .current,
        mode: CountdownCalendarMode = .startOfDay,
        convention: DayCountConvention = .zeroBased,
        displayStyle: CountdownDisplayStyle = .days
    ) -> CountdownPresentation {
        let status = status(
            for: targetDate,
            now: now,
            calendar: calendar,
            mode: mode,
            convention: convention
        )
        let valueText = displayText(
            for: status,
            targetDate: targetDate,
            now: now,
            calendar: calendar,
            convention: convention,
            displayStyle: displayStyle
        )

        return CountdownPresentation(status: status, valueText: valueText)
    }

    static func statusText(for status: CountdownStatus) -> String {
        switch status {
        case .future(let daysRemaining):
            return "还有 \(daysRemaining) 天"
        case .past(let daysElapsed):
            return "已过去 \(daysElapsed) 天"
        case .today:
            return "就是今天"
        }
    }

    private static func displayText(
        for status: CountdownStatus,
        targetDate: Date,
        now: Date,
        calendar: Calendar,
        convention: DayCountConvention,
        displayStyle: CountdownDisplayStyle
    ) -> String {
        guard status != .today else { return "今天" }

        let range = displayRange(
            for: status,
            targetDate: targetDate,
            now: now,
            calendar: calendar,
            convention: convention
        )

        switch displayStyle {
        case .days:
            return "\(formattedNumber(range.dayCount)) 天"
        case .weeks:
            return "\(formattedNumber(range.dayCount / 7)) 周"
        case .months:
            let months = calendar.dateComponents([.month], from: range.start, to: range.end).month ?? 0
            return "\(formattedNumber(months)) 月"
        case .years:
            let years = calendar.dateComponents([.year], from: range.start, to: range.end).year ?? 0
            return "\(formattedNumber(years)) 年"
        case .yearsMonths:
            let components = calendar.dateComponents([.year, .month], from: range.start, to: range.end)
            return "\(formattedNumber(components.year ?? 0)) 年 \(formattedNumber(components.month ?? 0)) 月"
        case .yearsMonthsDays:
            let components = calendar.dateComponents([.year, .month, .day], from: range.start, to: range.end)
            return "\(formattedNumber(components.year ?? 0)) 年 \(formattedNumber(components.month ?? 0)) 月 \(formattedNumber(components.day ?? 0)) 日"
        case .weeksDays:
            let weeks = range.dayCount / 7
            let days = range.dayCount % 7
            return "\(formattedNumber(weeks)) 周 \(formattedNumber(days)) 天"
        }
    }

    private static func displayRange(
        for status: CountdownStatus,
        targetDate: Date,
        now: Date,
        calendar: Calendar,
        convention: DayCountConvention
    ) -> (start: Date, end: Date, dayCount: Int) {
        let startOfNow = calendar.startOfDay(for: now)
        let startOfTarget = calendar.startOfDay(for: targetDate)

        switch status {
        case .future:
            let end = displayEndDate(startOfTarget, convention: convention, calendar: calendar)
            return (startOfNow, end, max(0, calendarDayDelta(from: startOfNow, to: end, calendar: calendar)))
        case .past:
            let end = displayEndDate(startOfNow, convention: convention, calendar: calendar)
            return (startOfTarget, end, max(0, calendarDayDelta(from: startOfTarget, to: end, calendar: calendar)))
        case .today:
            return (startOfNow, startOfNow, 0)
        }
    }

    private static func displayEndDate(
        _ endDate: Date,
        convention: DayCountConvention,
        calendar: Calendar
    ) -> Date {
        guard convention == .inclusive else { return endDate }
        return calendar.date(byAdding: .day, value: 1, to: endDate) ?? endDate
    }

    private static func adjustedDayCount(_ dayCount: Int, convention: DayCountConvention) -> Int {
        convention == .inclusive ? dayCount + 1 : dayCount
    }

    private static func calendarDayDelta(from start: Date, to end: Date, calendar: Calendar) -> Int {
        let startOfStart = calendar.startOfDay(for: start)
        let startOfEnd = calendar.startOfDay(for: end)
        return calendar.dateComponents([.day], from: startOfStart, to: startOfEnd).day ?? 0
    }

    private static func formattedNumber(_ value: Int) -> String {
        NumberFormatter.localizedString(from: NSNumber(value: value), number: .decimal)
    }
}
