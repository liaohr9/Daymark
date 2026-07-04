import XCTest
@testable import Daymark

@MainActor
final class DaymarkNavigationRouterTests: XCTestCase {
    func testRouteParsesEventURL() {
        let eventID = UUID(uuidString: "3A7F4F73-40BC-4E2C-A02B-19A8B6C62F3D")!
        let route = DaymarkNavigationRouter.route(
            from: URL(string: "daymark://event/\(eventID.uuidString)")!
        )

        XCTAssertEqual(route, .event(eventID))
    }

    func testRouteParsesEventsURL() {
        let route = DaymarkNavigationRouter.route(from: URL(string: "daymark://events")!)

        XCTAssertEqual(route, .events)
    }

    func testRouteRejectsInvalidURLs() {
        XCTAssertNil(DaymarkNavigationRouter.route(from: URL(string: "https://event/abc")!))
        XCTAssertNil(DaymarkNavigationRouter.route(from: URL(string: "daymark://event/not-a-uuid")!))
        XCTAssertNil(DaymarkNavigationRouter.route(from: URL(string: "daymark://settings")!))
    }

    func testEventDefaultsNormalizeInvalidValues() {
        XCTAssertEqual(DaymarkEventDefaults.normalizedSymbolName("  "), "calendar")
        XCTAssertEqual(DaymarkEventDefaults.normalizedSymbolName("star"), "star")
        XCTAssertEqual(DaymarkEventDefaults.normalizedHour(28), 23)
        XCTAssertEqual(DaymarkEventDefaults.normalizedMinute(-2), 0)
    }
}
