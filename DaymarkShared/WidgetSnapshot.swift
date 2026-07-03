import Foundation

struct WidgetEventSnapshot: Codable, Hashable, Identifiable {
    var id: UUID
    var title: String
    var targetDate: Date
    var calendarMode: CountdownCalendarMode
    var accentName: String
    var symbolName: String
    var isArchived: Bool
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
