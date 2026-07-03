import Foundation
import OSLog
import UserNotifications

private let notificationLogger = Logger(
    subsystem: DaymarkSharedConstants.logSubsystem,
    category: "NotificationScheduler"
)

struct DaymarkNotificationSchedule: Equatable {
    static let identifierPrefix = "daymark.event."
    static let targetIdentifierSuffix = ".target"

    let eventID: UUID
    let title: String
    let targetDate: Date
    let frequency: CountdownNotificationFrequency
    let hour: Int
    let minute: Int
    let weekday: CountdownNotificationWeekday
    let leadTime: CountdownNotificationLeadTime

    init(event: CountdownEvent) {
        eventID = event.id
        title = event.trimmedTitle
        targetDate = event.targetDate
        frequency = event.notificationFrequency
        hour = Self.normalizedHour(event.notificationHour)
        minute = Self.normalizedMinute(event.notificationMinute)
        weekday = event.notificationWeekday
        leadTime = event.notificationLeadTime
    }

    static func identifier(for eventID: UUID) -> String {
        "\(identifierPrefix)\(eventID.uuidString)"
    }

    static func targetIdentifier(for eventID: UUID) -> String {
        "\(identifier(for: eventID))\(targetIdentifierSuffix)"
    }

    var identifier: String {
        Self.identifier(for: eventID)
    }

    var targetIdentifier: String {
        Self.targetIdentifier(for: eventID)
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

    func targetReminderFireDate(now: Date = Date(), calendar: Calendar = .current) -> Date? {
        guard let daysBefore = leadTime.daysBefore,
              let reminderDate = calendar.date(byAdding: .day, value: -daysBefore, to: targetDate) else {
            return nil
        }

        var components = calendar.dateComponents([.year, .month, .day], from: reminderDate)
        components.calendar = calendar
        components.timeZone = calendar.timeZone
        components.hour = hour
        components.minute = minute
        components.second = 0

        guard let fireDate = calendar.date(from: components),
              fireDate > now else {
            return nil
        }

        return fireDate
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
    static let testNotificationIdentifier = "daymark.test.one-minute"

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
        let identifiers = eventIDs.flatMap { eventID in
            [
                DaymarkNotificationSchedule.identifier(for: eventID),
                DaymarkNotificationSchedule.targetIdentifier(for: eventID)
            ]
        }
        guard !identifiers.isEmpty else { return }

        center.removePendingNotificationRequests(withIdentifiers: identifiers)
        notificationLogger.info(
            "cancelNotifications identifiers=\(identifiers.count)"
        )
    }

    func scheduleOneMinuteTestNotification(completion: ((Bool, String) -> Void)? = nil) {
        notificationLogger.info("scheduleOneMinuteTestNotification start")

        center.getNotificationSettings { [weak self] settings in
            guard let self else { return }

            switch settings.authorizationStatus {
            case .authorized, .provisional:
                self.addOneMinuteTestNotification(completion: completion)
            case .notDetermined:
                self.requestAuthorization { granted in
                    guard granted else {
                        completion?(false, "通知权限未允许，测试通知没有安排。")
                        return
                    }
                    self.addOneMinuteTestNotification(completion: completion)
                }
            case .denied:
                notificationLogger.info("scheduleOneMinuteTestNotification skipped notificationsDenied")
                DispatchQueue.main.async {
                    completion?(false, "通知权限已被拒绝，请先在系统设置里允许 Daymark 通知。")
                }
            @unknown default:
                notificationLogger.info("scheduleOneMinuteTestNotification skipped unknownAuthorizationStatus")
                DispatchQueue.main.async {
                    completion?(false, "通知权限状态未知，测试通知没有安排。")
                }
            }
        }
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

    private func addOneMinuteTestNotification(completion: ((Bool, String) -> Void)? = nil) {
        center.removePendingNotificationRequests(withIdentifiers: [Self.testNotificationIdentifier])

        let content = UNMutableNotificationContent()
        content.title = "Daymark 测试通知"
        content.body = "如果你看到这条通知，分钟级本地通知可以正常投递。"
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 60, repeats: false)
        let request = UNNotificationRequest(
            identifier: Self.testNotificationIdentifier,
            content: content,
            trigger: trigger
        )

        center.add(request) { error in
            DispatchQueue.main.async {
                if let error {
                    notificationLogger.error(
                        "addOneMinuteTestNotification failed error=\(String(describing: error), privacy: .public)"
                    )
                    completion?(false, "测试通知安排失败：\(error.localizedDescription)")
                } else {
                    notificationLogger.info("addOneMinuteTestNotification success delaySeconds=60")
                    completion?(true, "已安排 1 分钟后的测试通知。")
                }
            }
        }
    }

    private func replacePendingRequests(with schedules: [DaymarkNotificationSchedule]) {
        removeAllDaymarkPendingRequests { [weak self] in
            guard let self else { return }

            notificationLogger.info(
                "replacePendingRequests adding schedules=\(schedules.count)"
            )

            for schedule in schedules {
                self.addNotifications(for: schedule)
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

    private func addNotifications(for schedule: DaymarkNotificationSchedule) {
        addRepeatingNotification(for: schedule)
        addTargetReminderIfNeeded(for: schedule)
    }

    private func addRepeatingNotification(for schedule: DaymarkNotificationSchedule) {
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

    private func addTargetReminderIfNeeded(for schedule: DaymarkNotificationSchedule) {
        guard let fireDate = schedule.targetReminderFireDate() else {
            notificationLogger.info(
                "addTargetReminder skipped eventID=\(schedule.eventID.uuidString, privacy: .public) leadTime=\(schedule.leadTime.rawValue, privacy: .public)"
            )
            return
        }

        let content = UNMutableNotificationContent()
        content.title = schedule.title
        content.body = targetReminderBody(for: schedule.leadTime)
        content.sound = .default
        content.userInfo = ["eventID": schedule.eventID.uuidString]

        let calendar = Calendar.current
        var components = calendar.dateComponents(
            [.year, .month, .day, .hour, .minute],
            from: fireDate
        )
        components.calendar = calendar
        components.timeZone = calendar.timeZone
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(
            identifier: schedule.targetIdentifier,
            content: content,
            trigger: trigger
        )

        center.add(request) { error in
            if let error {
                notificationLogger.error(
                    "addTargetReminder failed eventID=\(schedule.eventID.uuidString, privacy: .public) error=\(String(describing: error), privacy: .public)"
                )
            } else {
                notificationLogger.info(
                    "addTargetReminder success eventID=\(schedule.eventID.uuidString, privacy: .public) leadTime=\(schedule.leadTime.rawValue, privacy: .public) fireDate=\(fireDate, privacy: .public)"
                )
            }
        }
    }

    private func targetReminderBody(for leadTime: CountdownNotificationLeadTime) -> String {
        switch leadTime {
        case .none:
            "查看今天的计日状态。"
        case .sameDay:
            "目标日就是今天。"
        case .oneDay:
            "距离目标日还有 1 天。"
        case .threeDays:
            "距离目标日还有 3 天。"
        case .sevenDays:
            "距离目标日还有 7 天。"
        }
    }
}
