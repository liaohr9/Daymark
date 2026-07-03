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
            let adjusted = convention == .inclusive ? dayDelta + 1 : dayDelta
            return .future(daysRemaining: adjusted)
        }

        if dayDelta < 0 {
            return .past(daysElapsed: abs(dayDelta))
        }

        switch mode {
        case .startOfDay:
            return .today
        case .exactTime:
            if targetDate > now {
                return .future(daysRemaining: 0)
            }
            if targetDate < now {
                return .past(daysElapsed: 0)
            }
            return .today
        }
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

    private static func calendarDayDelta(from start: Date, to end: Date, calendar: Calendar) -> Int {
        let startOfStart = calendar.startOfDay(for: start)
        let startOfEnd = calendar.startOfDay(for: end)
        return calendar.dateComponents([.day], from: startOfStart, to: startOfEnd).day ?? 0
    }
}
