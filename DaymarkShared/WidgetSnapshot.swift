import Foundation

struct WidgetEventSnapshot: Codable, Hashable, Identifiable {
    var id: UUID
    var title: String
    var targetDate: Date
    var calendarMode: CountdownCalendarMode
    var dayCountConvention: DayCountConvention
    var displayStyle: CountdownDisplayStyle
    var accentName: String
    var symbolName: String
    var isArchived: Bool

    init(
        id: UUID,
        title: String,
        targetDate: Date,
        calendarMode: CountdownCalendarMode,
        dayCountConvention: DayCountConvention = .zeroBased,
        displayStyle: CountdownDisplayStyle = .days,
        accentName: String,
        symbolName: String,
        isArchived: Bool
    ) {
        self.id = id
        self.title = title
        self.targetDate = targetDate
        self.calendarMode = calendarMode
        self.dayCountConvention = dayCountConvention
        self.displayStyle = displayStyle
        self.accentName = accentName
        self.symbolName = symbolName
        self.isArchived = isArchived
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case title
        case targetDate
        case calendarMode
        case dayCountConvention
        case displayStyle
        case accentName
        case symbolName
        case isArchived
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        id = try container.decode(UUID.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        targetDate = try container.decode(Date.self, forKey: .targetDate)
        calendarMode = try container.decode(CountdownCalendarMode.self, forKey: .calendarMode)
        dayCountConvention = try container.decodeIfPresent(DayCountConvention.self, forKey: .dayCountConvention) ?? .zeroBased
        displayStyle = try container.decodeIfPresent(CountdownDisplayStyle.self, forKey: .displayStyle) ?? .days
        accentName = try container.decode(String.self, forKey: .accentName)
        symbolName = try container.decode(String.self, forKey: .symbolName)
        isArchived = try container.decode(Bool.self, forKey: .isArchived)
    }
}

struct WidgetSnapshot: Codable, Hashable {
    var generatedAt: Date
    var defaultEventID: UUID?
    var events: [WidgetEventSnapshot]

    static let empty = WidgetSnapshot(generatedAt: Date(), defaultEventID: nil, events: [])

    var activeEvents: [WidgetEventSnapshot] {
        events.filter { !$0.isArchived }
    }

    func event(matching id: UUID?) -> WidgetEventSnapshot? {
        if let id, let event = activeEvents.first(where: { $0.id == id }) {
            return event
        }
        if let defaultEventID, let event = activeEvents.first(where: { $0.id == defaultEventID }) {
            return event
        }
        return activeEvents.sorted { $0.targetDate < $1.targetDate }.first
    }
}
