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
            "当天为 0 天"
        case .inclusive:
            "包含当天"
        }
    }
}

@Model
final class CountdownEvent {
    @Attribute(.unique) var id: UUID
    var title: String
    var targetDate: Date
    var calendarModeRawValue: String
    var accentName: String
    var symbolName: String
    var isArchived: Bool
    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        title: String,
        targetDate: Date,
        calendarMode: CountdownCalendarMode = .startOfDay,
        accentName: String = "blue",
        symbolName: String = "calendar",
        isArchived: Bool = false,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.targetDate = targetDate
        self.calendarModeRawValue = calendarMode.rawValue
        self.accentName = accentName
        self.symbolName = symbolName
        self.isArchived = isArchived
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

    var trimmedTitle: String {
        let value = title.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? "未命名事件" : value
    }

    func snapshot() -> WidgetEventSnapshot {
        WidgetEventSnapshot(
            id: id,
            title: trimmedTitle,
            targetDate: targetDate,
            calendarMode: calendarMode,
            accentName: accentName,
            symbolName: symbolName,
            isArchived: isArchived
        )
    }
}
