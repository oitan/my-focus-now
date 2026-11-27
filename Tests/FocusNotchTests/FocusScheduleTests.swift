import Foundation
import XCTest
@testable import FocusNotch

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

    func testTaskExpiresAtLocalMidnight() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "Asia/Aqtobe"))
        let midnight = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 11, day: 28)))
        let yesterday = midnight.addingTimeInterval(-1)
        let focus = DailyFocus(task: "Finish the draft", day: yesterday)

        XCTAssertEqual(focus.taskForToday(at: yesterday, calendar: calendar), "Finish the draft")
        XCTAssertNil(focus.taskForToday(at: midnight, calendar: calendar))
    }
}
