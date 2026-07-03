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

enum CountdownNotificationFrequency: String, CaseIterable, Codable, Identifiable {
    case daily
    case weekly
    case yearly

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .daily:
            "每日"
        case .weekly:
            "每周"
        case .yearly:
            "每年"
        }
    }
}

enum CountdownNotificationWeekday: Int, CaseIterable, Codable, Identifiable {
    case sunday = 1
    case monday = 2
    case tuesday = 3
    case wednesday = 4
    case thursday = 5
    case friday = 6
    case saturday = 7

    var id: Int { rawValue }

    var displayName: String {
        switch self {
        case .sunday:
            "周日"
        case .monday:
            "周一"
        case .tuesday:
            "周二"
        case .wednesday:
            "周三"
        case .thursday:
            "周四"
        case .friday:
            "周五"
        case .saturday:
            "周六"
        }
    }
}

enum CountdownNotificationLeadTime: String, CaseIterable, Codable, Identifiable {
    case none
    case sameDay
    case oneDay
    case threeDays
    case sevenDays

    var id: String { rawValue }

    var daysBefore: Int? {
        switch self {
        case .none:
            nil
        case .sameDay:
            0
        case .oneDay:
            1
        case .threeDays:
            3
        case .sevenDays:
            7
        }
    }

    var displayName: String {
        switch self {
        case .none:
            "不提醒"
        case .sameDay:
            "当天"
        case .oneDay:
            "提前 1 天"
        case .threeDays:
            "提前 3 天"
        case .sevenDays:
            "提前 7 天"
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
    var notificationEnabled: Bool = false
    var notificationFrequencyRawValue: String = CountdownNotificationFrequency.daily.rawValue
    var notificationHour: Int = 9
    var notificationMinute: Int = 0
    var notificationWeekdayRawValue: Int = CountdownNotificationWeekday.monday.rawValue
    var notificationLeadTimeRawValue: String = CountdownNotificationLeadTime.none.rawValue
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
        notificationEnabled: Bool = false,
        notificationFrequency: CountdownNotificationFrequency = .daily,
        notificationHour: Int = 9,
        notificationMinute: Int = 0,
        notificationWeekday: CountdownNotificationWeekday = .monday,
        notificationLeadTime: CountdownNotificationLeadTime = .none,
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
        self.notificationEnabled = notificationEnabled
        self.notificationFrequencyRawValue = notificationFrequency.rawValue
        self.notificationHour = notificationHour
        self.notificationMinute = notificationMinute
        self.notificationWeekdayRawValue = notificationWeekday.rawValue
        self.notificationLeadTimeRawValue = notificationLeadTime.rawValue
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

    var notificationFrequency: CountdownNotificationFrequency {
        get { CountdownNotificationFrequency(rawValue: notificationFrequencyRawValue) ?? .daily }
        set {
            notificationFrequencyRawValue = newValue.rawValue
            updatedAt = Date()
        }
    }

    var notificationWeekday: CountdownNotificationWeekday {
        get { CountdownNotificationWeekday(rawValue: notificationWeekdayRawValue) ?? .monday }
        set {
            notificationWeekdayRawValue = newValue.rawValue
            updatedAt = Date()
        }
    }

    var notificationLeadTime: CountdownNotificationLeadTime {
        get { CountdownNotificationLeadTime(rawValue: notificationLeadTimeRawValue) ?? .none }
        set {
            notificationLeadTimeRawValue = newValue.rawValue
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
