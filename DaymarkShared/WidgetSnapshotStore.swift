import Foundation
import Darwin
import OSLog

private let widgetSnapshotLogger = Logger(
    subsystem: DaymarkSharedConstants.logSubsystem,
    category: "WidgetSnapshotStore"
)

struct WidgetSnapshotStore {
    static let shared = WidgetSnapshotStore()

    static var usesAppGroupSnapshotStore: Bool {
        #if USE_APP_GROUP_WIDGET_SNAPSHOT
        true
        #else
        false
        #endif
    }

    private let encoder: JSONEncoder
    private let decoder: JSONDecoder
    private let fileManager: FileManager

    init(fileManager: FileManager = .default) {
        self.fileManager = fileManager

        encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

        decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
    }

    func loadSnapshot() -> WidgetSnapshot {
        let url = snapshotURL()
        let exists = fileManager.fileExists(atPath: url.path)
        let processName = ProcessInfo.processInfo.processName
        let bundleID = Bundle.main.bundleIdentifier ?? "unknown"

        widgetSnapshotLogger.info(
            "loadSnapshot start process=\(processName, privacy: .public) bundle=\(bundleID, privacy: .public) path=\(url.path, privacy: .public) exists=\(exists)"
        )

        let data: Data
        do {
            data = try Data(contentsOf: url)
        } catch {
            widgetSnapshotLogger.error(
                "loadSnapshot readFailed path=\(url.path, privacy: .public) exists=\(exists) error=\(String(describing: error), privacy: .public)"
            )
            return .empty
        }

        do {
            let snapshot = try decoder.decode(WidgetSnapshot.self, from: data)
            let defaultEventID = snapshot.defaultEventID?.uuidString ?? "nil"
            widgetSnapshotLogger.info(
                "loadSnapshot success bytes=\(data.count) events=\(snapshot.events.count) activeEvents=\(snapshot.activeEvents.count) defaultEventID=\(defaultEventID, privacy: .public)"
            )
            return snapshot
        } catch {
            widgetSnapshotLogger.error(
                "loadSnapshot decodeFailed bytes=\(data.count) path=\(url.path, privacy: .public) error=\(String(describing: error), privacy: .public)"
            )
            return .empty
        }
    }

    func saveSnapshot(_ snapshot: WidgetSnapshot) throws {
        let directory = containerURL()
        let url = snapshotURL()
        let defaultEventID = snapshot.defaultEventID?.uuidString ?? "nil"
        widgetSnapshotLogger.info(
            "saveSnapshot start directory=\(directory.path, privacy: .public) path=\(url.path, privacy: .public) events=\(snapshot.events.count) activeEvents=\(snapshot.activeEvents.count) defaultEventID=\(defaultEventID, privacy: .public)"
        )
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        let data = try encoder.encode(snapshot)
        try data.write(to: url, options: [.atomic])
        widgetSnapshotLogger.info(
            "saveSnapshot success bytes=\(data.count) path=\(url.path, privacy: .public)"
        )
    }

    func snapshotURL() -> URL {
        containerURL().appendingPathComponent(DaymarkSharedConstants.widgetSnapshotFileName)
    }

    private func containerURL() -> URL {
        #if USE_APP_GROUP_WIDGET_SNAPSHOT
        if Self.usesAppGroupSnapshotStore {
            if let url = fileManager.containerURL(
                forSecurityApplicationGroupIdentifier: DaymarkSharedConstants.appGroupIdentifier
            ) {
                widgetSnapshotLogger.info(
                    "containerURL usingAppGroup path=\(url.path, privacy: .public)"
                )
                return url
            }

            widgetSnapshotLogger.error(
                "containerURL appGroupUnavailable identifier=\(DaymarkSharedConstants.appGroupIdentifier, privacy: .public)"
            )
        }
        #endif

        let fallbackURL = userHomeDirectory()
            .appendingPathComponent("Library", isDirectory: true)
            .appendingPathComponent("Application Support", isDirectory: true)
            .appendingPathComponent("Daymark", isDirectory: true)
            .appendingPathComponent(DaymarkSharedConstants.fallbackSnapshotDirectoryName, isDirectory: true)
        widgetSnapshotLogger.info(
            "containerURL usingFallback path=\(fallbackURL.path, privacy: .public)"
        )
        return fallbackURL
    }

    private func userHomeDirectory() -> URL {
        let accountName = NSUserName()
        if let homePath = NSHomeDirectoryForUser(accountName),
           !homePath.contains("/Library/Containers/") {
            return URL(fileURLWithPath: homePath, isDirectory: true)
        }

        let standardUserHome = URL(fileURLWithPath: "/Users", isDirectory: true)
            .appendingPathComponent(accountName, isDirectory: true)
        if fileManager.fileExists(atPath: standardUserHome.path) {
            return standardUserHome
        }

        if let passwd = getpwuid(getuid()), let homePath = passwd.pointee.pw_dir {
            return URL(fileURLWithPath: String(cString: homePath), isDirectory: true)
        }

        return fileManager.homeDirectoryForCurrentUser
    }
}
