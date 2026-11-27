import Foundation
import XCTest
@testable import MyFocusNow

final class FocusTasksTests: XCTestCase {
    func testReplacementAndCompletionPersistAsSeparateStates() throws {
        var tasks = FocusTasks()
        tasks.active = "First"
        tasks.active = "Second"
        let completion = Date(timeIntervalSince1970: 1_800_000_000)
        tasks.markDone(at: completion)
        tasks.markDone(at: completion)
        XCTAssertTrue(tasks.active.isEmpty)

        tasks.active = "Third"
        tasks.markDone(at: completion.addingTimeInterval(60))
        tasks.active = "Current"
        let saved = try JSONEncoder().encode(tasks)
        let restored = try JSONDecoder().decode(FocusTasks.self, from: saved)

        XCTAssertEqual(restored.active, "Current")
        XCTAssertEqual(restored.completed.map(\.task), ["Third", "Second"])
        XCTAssertEqual(restored.completed.last?.date, completion)
    }
}
