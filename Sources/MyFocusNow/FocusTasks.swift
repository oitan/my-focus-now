import Foundation

struct FocusTasks: Codable {
    struct Completed: Codable, Identifiable {
        let id: UUID
        let task: String
        let date: Date
    }

    struct Saved: Codable, Identifiable {
        let id: UUID
        let task: String
    }

    var active = ""
    private(set) var completed: [Completed] = []
    private(set) var saved: [Saved] = []

    init() {}

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        active = try values.decode(String.self, forKey: .active)
        completed = try values.decode([Completed].self, forKey: .completed)
        saved = try values.decodeIfPresent([Saved].self, forKey: .saved) ?? []
    }

    mutating func putAway() {
        addSaved(active)
        active = ""
    }

    mutating func addSaved(_ task: String) {
        guard !task.isEmpty else { return }
        saved.insert(Saved(id: UUID(), task: task), at: 0)
    }

    mutating func resume(_ id: UUID) -> Bool {
        guard let index = saved.firstIndex(where: { $0.id == id }) else { return false }
        let task = saved.remove(at: index)
        putAway()
        active = task.task
        return true
    }

    mutating func removeSaved(_ id: UUID) {
        saved.removeAll { $0.id == id }
    }

    mutating func markSavedDone(_ id: UUID, at date: Date) {
        guard let index = saved.firstIndex(where: { $0.id == id }) else { return }
        let item = saved.remove(at: index)
        completed.insert(Completed(id: item.id, task: item.task, date: date), at: 0)
    }

    static func normalized(_ input: String) -> String {
        let text = input.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        return String(text.prefix(120))
    }

    mutating func markDone(at date: Date) {
        guard !active.isEmpty else { return }
        completed.insert(Completed(id: UUID(), task: active, date: date), at: 0)
        active = ""
    }
}
