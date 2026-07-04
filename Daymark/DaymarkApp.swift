//
//  DaymarkApp.swift
//  Daymark
//
//  Created by liaohr on 2026/7/2.
//

import AppKit
import OSLog
import SwiftUI
import SwiftData
import UserNotifications

private let appNotificationLogger = Logger(
    subsystem: DaymarkSharedConstants.logSubsystem,
    category: "NotificationDelegate"
)

private let appCommandLogger = Logger(
    subsystem: DaymarkSharedConstants.logSubsystem,
    category: "Commands"
)

final class DaymarkNotificationDelegate: NSObject, NSApplicationDelegate, UNUserNotificationCenterDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        UNUserNotificationCenter.current().delegate = self
        appNotificationLogger.info("notification delegate registered")
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        appNotificationLogger.info(
            "willPresent notificationID=\(notification.request.identifier, privacy: .public)"
        )
        completionHandler([.banner, .list, .sound])
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let eventID = response.notification.request.content.userInfo["eventID"] as? String ?? "nil"
        appNotificationLogger.info(
            "didReceive notificationID=\(response.notification.request.identifier, privacy: .public) eventID=\(eventID, privacy: .public)"
        )
        completionHandler()
    }
}

@main
struct DaymarkApp: App {
    @NSApplicationDelegateAdaptor(DaymarkNotificationDelegate.self) private var notificationDelegate

    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            CountdownEvent.self,
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(sharedModelContainer)
        .commands {
            DaymarkViewCommands()
        }

        Settings {
            SettingsView()
        }
    }
}

private struct DaymarkViewCommands: Commands {
    @AppStorage(DaymarkSharedConstants.eventSortOrderKey) private var eventSortOrderRawValue = EventSortOrder.targetDateAscending.rawValue

    var body: some Commands {
        CommandGroup(after: .sidebar) {
            Picker("事件排序", selection: eventSortOrderBinding) {
                ForEach(EventSortOrder.allCases) { sortOrder in
                    Label(sortOrder.displayName, systemImage: sortOrder.systemImageName)
                        .tag(sortOrder)
                }
            }
        }
    }

    private var eventSortOrder: EventSortOrder {
        EventSortOrder(rawValue: eventSortOrderRawValue) ?? .targetDateAscending
    }

    private var eventSortOrderBinding: Binding<EventSortOrder> {
        Binding(
            get: { eventSortOrder },
            set: { newValue in
                eventSortOrderRawValue = newValue.rawValue
                appCommandLogger.info(
                    "eventSortOrder changed from view menu value=\(newValue.rawValue, privacy: .public)"
                )
            }
        )
    }
}
