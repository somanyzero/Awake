import XCTest
@testable import Awake

final class SessionTests: XCTestCase {
    func testCountdown() {
        XCTAssertEqual(Session.clock(3600), "01:00:00")
        XCTAssertEqual(Session.clock(59.3), "00:01:00")
        XCTAssertEqual(Session.clock(-1), "00:00:00")
    }
    func testExpiry() {
        let now = Date()
        XCTAssertTrue(Session(end: now, app: nil).finished(at: now))
        XCTAssertFalse(Session(end: nil, app: nil).finished(at: now))
    }
    @MainActor func testSwitchesAndExtension() throws {
        let m = CaffeinateManager()
        defer { m.stop() }
        m.start(seconds: 60)
        let deadline = try XCTUnwrap(m.session?.end)
        let old = m.display
        m.display.toggle()
        m.display = old
        XCTAssertEqual(m.session?.end, deadline)
        m.extend()
        XCTAssertEqual(m.session?.end, deadline.addingTimeInterval(900))
        m.stop()
        XCTAssertFalse(m.active)
        m.start(seconds: -1)
        XCTAssertFalse(m.active)
    }
}
