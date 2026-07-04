import Foundation
import Combine
import OSLog

private let navigationLogger = Logger(
    subsystem: DaymarkSharedConstants.logSubsystem,
    category: "Navigation"
)

enum DaymarkNavigationRoute: Equatable {
    case event(UUID)
    case events
}

extension Notification.Name {
    static let daymarkOpenEvent = Notification.Name("daymark.openEvent")
}

@MainActor
final class DaymarkNavigationRouter: ObservableObject {
    @Published private(set) var route: DaymarkNavigationRoute?

    func handle(_ url: URL) {
        guard let parsedRoute = Self.route(from: url) else {
            navigationLogger.info("ignored URL=\(url.absoluteString, privacy: .public)")
            return
        }

        route(to: parsedRoute)
    }

    func openEvent(_ eventID: UUID) {
        route(to: .event(eventID))
    }

    static func route(from url: URL) -> DaymarkNavigationRoute? {
        guard url.scheme?.lowercased() == "daymark" else { return nil }

        switch url.host?.lowercased() {
        case "event":
            guard let idComponent = url.pathComponents.dropFirst().first,
                  let eventID = UUID(uuidString: idComponent) else {
                return nil
            }
            return .event(eventID)
        case "events":
            return .events
        default:
            return nil
        }
    }

    private func route(to route: DaymarkNavigationRoute) {
        self.route = route
        navigationLogger.info("route requested value=\(String(describing: route), privacy: .public)")
    }
}
