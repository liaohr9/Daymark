import Foundation
import OSLog
import UserNotifications

private let notificationLogger = Logger(
    subsystem: DaymarkSharedConstants.logSubsystem,
    category: "NotificationScheduler"
)

struct DaymarkNotificationSchedule: Equatable {
    static let identifierPrefix = "daymark.event."

    let eventID: UUID
    let title: String
    let targetDate: Date
    let frequency: CountdownNotificationFrequency
    let hour: Int
    let minute: Int
    let weekday: CountdownNotificationWeekday

    init(event: CountdownEvent) {
        eventID = event.id
        title = event.trimmedTitle
        targetDate = event.targetDate
        frequency = event.notificationFrequency
        hour = Self.normalizedHour(event.notificationHour)
        minute = Self.normalizedMinute(event.notificationMinute)
        weekday = event.notificationWeekday
    }

    static func identifier(for eventID: UUID) -> String {
        "\(identifierPrefix)\(eventID.uuidString)"
    }

    var identifier: String {
        Self.identifier(for: eventID)
    }

    func dateComponents(calendar: Calendar = .current) -> DateComponents {
        var components = DateComponents()
        components.calendar = calendar
        components.timeZone = calendar.timeZone
        components.hour = hour
        components.minute = minute

        switch frequency {
        case .daily:
            break
        case .weekly:
            components.weekday = weekday.rawValue
        case .yearly:
            let targetComponents = calendar.dateComponents([.month, .day], from: targetDate)
            components.month = targetComponents.month
            components.day = targetComponents.day
        }

        return components
    }

    static func normalizedHour(_ value: Int) -> Int {
        min(max(value, 0), 23)
    }

    static func normalizedMinute(_ value: Int) -> Int {
        min(max(value, 0), 59)
    }
}

final class DaymarkNotificationScheduler {
    static let shared = DaymarkNotificationScheduler()

    private let center: UNUserNotificationCenter

    init(center: UNUserNotificationCenter = .current()) {
        self.center = center
    }

    func requestAuthorization(completion: ((Bool) -> Void)? = nil) {
        notificationLogger.info("requestAuthorization start")
        center.requestAuthorization(options: [.alert, .sound]) { granted, error in
            if let error {
                notificationLogger.error(
                    "requestAuthorization failed error=\(String(describing: error), privacy: .public)"
                )
            } else {
                notificationLogger.info("requestAuthorization completed granted=\(granted)")
            }

            DispatchQueue.main.async {
                completion?(granted)
            }
        }
    }

    func authorizationStatus(completion: @escaping (UNAuthorizationStatus) -> Void) {
        center.getNotificationSettings { settings in
            DispatchQueue.main.async {
                completion(settings.authorizationStatus)
            }
        }
    }

    func syncNotifications(for events: [CountdownEvent]) {
        let schedules = Self.schedules(for: events)
        notificationLogger.info(
            "sync start events=\(events.count) schedules=\(schedules.count)"
        )

        center.getNotificationSettings { [weak self] settings in
            guard let self else { return }

            switch settings.authorizationStatus {
            case .authorized, .provisional:
                self.replacePendingRequests(with: schedules)
            case .notDetermined:
                guard !schedules.isEmpty else {
                    self.removeAllDaymarkPendingRequests()
                    return
                }
                self.requestAuthorization { granted in
                    guard granted else {
                        self.removeAllDaymarkPendingRequests()
                        return
                    }
                    self.replacePendingRequests(with: schedules)
                }
            case .denied:
                notificationLogger.info("sync skipped notificationsDenied schedules=\(schedules.count)")
                self.removeAllDaymarkPendingRequests()
            @unknown default:
                notificationLogger.info("sync skipped unknownAuthorizationStatus schedules=\(schedules.count)")
                self.removeAllDaymarkPendingRequests()
            }
        }
    }

    func cancelNotifications(for eventIDs: [UUID]) {
        let identifiers = eventIDs.map { eventID in
            DaymarkNotificationSchedule.identifier(for: eventID)
        }
        guard !identifiers.isEmpty else { return }

        center.removePendingNotificationRequests(withIdentifiers: identifiers)
        notificationLogger.info(
            "cancelNotifications identifiers=\(identifiers.count)"
        )
    }

    static func schedules(for events: [CountdownEvent]) -> [DaymarkNotificationSchedule] {
        events.compactMap { event in
            guard event.notificationEnabled,
                  !event.isArchived,
                  !event.isInTrash else {
                return nil
            }

            return DaymarkNotificationSchedule(event: event)
        }
    }

    private func replacePendingRequests(with schedules: [DaymarkNotificationSchedule]) {
        removeAllDaymarkPendingRequests { [weak self] in
            guard let self else { return }

            notificationLogger.info(
                "replacePendingRequests adding schedules=\(schedules.count)"
            )

            for schedule in schedules {
                self.addNotification(for: schedule)
            }
        }
    }

    private func removeAllDaymarkPendingRequests(completion: (() -> Void)? = nil) {
        center.getPendingNotificationRequests { [weak self] requests in
            guard let self else { return }

            let identifiers = requests
                .map(\.identifier)
                .filter { $0.hasPrefix(DaymarkNotificationSchedule.identifierPrefix) }

            if !identifiers.isEmpty {
                self.center.removePendingNotificationRequests(withIdentifiers: identifiers)
            }

            notificationLogger.info(
                "removeAllDaymarkPendingRequests count=\(identifiers.count)"
            )
            completion?()
        }
    }

    private func addNotification(for schedule: DaymarkNotificationSchedule) {
        let content = UNMutableNotificationContent()
        content.title = schedule.title
        content.body = "查看今天的计日状态。"
        content.sound = .default
        content.userInfo = ["eventID": schedule.eventID.uuidString]

        let trigger = UNCalendarNotificationTrigger(
            dateMatching: schedule.dateComponents(),
            repeats: true
        )
        let request = UNNotificationRequest(
            identifier: schedule.identifier,
            content: content,
            trigger: trigger
        )

        center.add(request) { error in
            if let error {
                notificationLogger.error(
                    "addNotification failed eventID=\(schedule.eventID.uuidString, privacy: .public) error=\(String(describing: error), privacy: .public)"
                )
            } else {
                notificationLogger.info(
                    "addNotification success eventID=\(schedule.eventID.uuidString, privacy: .public) frequency=\(schedule.frequency.rawValue, privacy: .public) hour=\(schedule.hour) minute=\(schedule.minute)"
                )
            }
        }
    }
}
