import Foundation
import XCTest
@testable import MyFocusNow

final class FocusTasksTests: XCTestCase {
    func testAddSavedPersistsAtTopWithoutChangingActiveTask() throws {
        var tasks = FocusTasks()
        tasks.active = "Earlier"
        tasks.putAway()
        tasks.active = "Current"

        tasks.addSaved("New task")
        tasks.addSaved("")

        let data = try JSONEncoder().encode(tasks)
        let restored = try JSONDecoder().decode(FocusTasks.self, from: data)
        XCTAssertEqual(restored.active, "Current")
        XCTAssertEqual(restored.saved.map(\.task), ["New task", "Earlier"])
        XCTAssertTrue(restored.completed.isEmpty)
    }

    func testResumeSwapsActiveTaskAndPersistsSavedTask() throws {
        let oldData = Data(#"{"active":"First","completed":[]}"#.utf8)
        var tasks = try JSONDecoder().decode(FocusTasks.self, from: oldData)
        XCTAssertTrue(tasks.saved.isEmpty)

        tasks.putAway()
        XCTAssertTrue(tasks.active.isEmpty)
        let saved = try XCTUnwrap(tasks.saved.first)
        tasks.active = "Second"
        XCTAssertTrue(tasks.resume(saved.id))
        XCTAssertFalse(tasks.resume(saved.id))

        let data = try JSONEncoder().encode(tasks)
        let restored = try JSONDecoder().decode(FocusTasks.self, from: data)
        XCTAssertEqual(restored.active, "First")
        XCTAssertEqual(restored.saved.map(\.task), ["Second"])
        XCTAssertTrue(restored.completed.isEmpty)
    }

    func testRemovePersistsOnlyTheSelectedSavedTaskDeletion() throws {
        var tasks = FocusTasks()
        tasks.active = "Keep"
        tasks.putAway()
        tasks.active = "Remove"
        tasks.putAway()
        let removed = try XCTUnwrap(tasks.saved.first)
        tasks.active = "Current"

        tasks.removeSaved(removed.id)

        let data = try JSONEncoder().encode(tasks)
        let restored = try JSONDecoder().decode(FocusTasks.self, from: data)
        XCTAssertEqual(restored.saved.map(\.task), ["Keep"])
        XCTAssertEqual(restored.active, "Current")
    }

    func testMarkSavedDoneCompletesOnlyTheSelectedTask() throws {
        var tasks = FocusTasks()
        tasks.active = "Keep"
        tasks.putAway()
        tasks.active = "Finish"
        tasks.putAway()
        let item = try XCTUnwrap(tasks.saved.first)
        tasks.active = "Current"
        let date = Date(timeIntervalSince1970: 1_800_000_000)

        tasks.markSavedDone(item.id, at: date)
        tasks.markSavedDone(item.id, at: date)

        XCTAssertEqual(tasks.active, "Current")
        XCTAssertEqual(tasks.saved.map(\.task), ["Keep"])
        XCTAssertEqual(tasks.completed.map(\.task), ["Finish"])
        XCTAssertEqual(tasks.completed.first?.date, date)
    }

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
