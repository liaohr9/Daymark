import Foundation
import SwiftData

enum CountdownCalendarMode: String, CaseIterable, Codable, Identifiable {
    case startOfDay
    case exactTime

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .startOfDay:
            "按日期"
        case .exactTime:
            "按具体时间"
        }
    }
}

enum DayCountConvention: String, CaseIterable, Codable, Identifiable {
    case zeroBased
    case inclusive

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .zeroBased:
            "第一天不算"
        case .inclusive:
            "第一天计入"
        }
    }
}

enum CountdownDisplayStyle: String, CaseIterable, Codable, Identifiable {
    case days
    case weeks
    case months
    case years
    case yearsMonths
    case yearsMonthsDays
    case weeksDays

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .days:
            "天"
        case .weeks:
            "周"
        case .months:
            "月"
        case .years:
            "年"
        case .yearsMonths:
            "年 + 月"
        case .yearsMonthsDays:
            "年 + 月 + 日"
        case .weeksDays:
            "周 + 日"
        }
    }
}

@Model
final class CountdownEvent {
    static let trashRetentionDays = 7

    @Attribute(.unique) var id: UUID
    var title: String
    var targetDate: Date
    var calendarModeRawValue: String
    var dayCountConventionRawValue: String = DayCountConvention.zeroBased.rawValue
    var displayStyleRawValue: String = CountdownDisplayStyle.days.rawValue
    var accentName: String
    var symbolName: String
    var isArchived: Bool
    var deletedAt: Date?
    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        title: String,
        targetDate: Date,
        calendarMode: CountdownCalendarMode = .startOfDay,
        dayCountConvention: DayCountConvention = .zeroBased,
        displayStyle: CountdownDisplayStyle = .days,
        accentName: String = "blue",
        symbolName: String = "calendar",
        isArchived: Bool = false,
        deletedAt: Date? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.targetDate = targetDate
        self.calendarModeRawValue = calendarMode.rawValue
        self.dayCountConventionRawValue = dayCountConvention.rawValue
        self.displayStyleRawValue = displayStyle.rawValue
        self.accentName = accentName
        self.symbolName = symbolName
        self.isArchived = isArchived
        self.deletedAt = deletedAt
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var calendarMode: CountdownCalendarMode {
        get { CountdownCalendarMode(rawValue: calendarModeRawValue) ?? .startOfDay }
        set {
            calendarModeRawValue = newValue.rawValue
            updatedAt = Date()
        }
    }

    var dayCountConvention: DayCountConvention {
        get { DayCountConvention(rawValue: dayCountConventionRawValue) ?? .zeroBased }
        set {
            dayCountConventionRawValue = newValue.rawValue
            updatedAt = Date()
        }
    }

    var displayStyle: CountdownDisplayStyle {
        get { CountdownDisplayStyle(rawValue: displayStyleRawValue) ?? .days }
        set {
            displayStyleRawValue = newValue.rawValue
            updatedAt = Date()
        }
    }

    var trimmedTitle: String {
        let value = title.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? "未命名事件" : value
    }

    var isInTrash: Bool {
        deletedAt != nil
    }

    static func trashExpirationDate(for deletedAt: Date, calendar: Calendar = .current) -> Date {
        calendar.date(byAdding: .day, value: trashRetentionDays, to: deletedAt) ?? deletedAt
    }

    static func isTrashExpired(
        deletedAt: Date,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> Bool {
        trashExpirationDate(for: deletedAt, calendar: calendar) <= now
    }

    static func trashDaysRemaining(
        deletedAt: Date,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> Int {
        let expirationDate = trashExpirationDate(for: deletedAt, calendar: calendar)
        guard expirationDate > now else { return 0 }

        let secondsRemaining = expirationDate.timeIntervalSince(now)
        return max(1, Int(ceil(secondsRemaining / 86_400)))
    }

    func snapshot() -> WidgetEventSnapshot {
        WidgetEventSnapshot(
            id: id,
            title: trimmedTitle,
            targetDate: targetDate,
            calendarMode: calendarMode,
            dayCountConvention: dayCountConvention,
            displayStyle: displayStyle,
            accentName: accentName,
            symbolName: symbolName,
            isArchived: isArchived
        )
    }
}
