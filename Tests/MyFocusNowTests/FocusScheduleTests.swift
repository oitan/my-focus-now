import Foundation
import XCTest
@testable import MyFocusNow

final class FocusScheduleTests: XCTestCase {
    func testMinuteCadenceAndNoReplayAfterSleep() {
        var schedule = FocusSchedule()
        schedule.restart(at: 100)
        XCTAssertFalse(schedule.isDue(at: 159.9))
        XCTAssertTrue(schedule.isDue(at: 160))
        XCTAssertFalse(schedule.isDue(at: 160))
        XCTAssertTrue(schedule.isDue(at: 220))
        XCTAssertTrue(schedule.isDue(at: 900))
        XCTAssertFalse(schedule.isDue(at: 959.9))
        XCTAssertTrue(schedule.isDue(at: 960))
    }

    func testPauseAndResume() {
        var schedule = FocusSchedule()
        schedule.restart(at: 100)
        schedule.stop()
        XCTAssertFalse(schedule.isDue(at: 500))
        schedule.restart(at: 500)
        XCTAssertFalse(schedule.isDue(at: 559.9))
        XCTAssertTrue(schedule.isDue(at: 560))
    }
}
