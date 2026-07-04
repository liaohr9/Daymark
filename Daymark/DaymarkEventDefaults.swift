import Foundation

enum DaymarkEventDefaults {
    static let symbolName = "calendar"
    static let notificationHour = 9
    static let notificationMinute = 0

    static func normalizedSymbolName(_ value: String) -> String {
        let trimmedValue = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmedValue.isEmpty ? symbolName : trimmedValue
    }

    static func normalizedHour(_ value: Int) -> Int {
        DaymarkNotificationSchedule.normalizedHour(value)
    }

    static func normalizedMinute(_ value: Int) -> Int {
        DaymarkNotificationSchedule.normalizedMinute(value)
    }
}
