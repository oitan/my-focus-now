import Foundation

struct FocusTasks: Codable {
    struct Completed: Codable, Identifiable {
        let id: UUID
        let task: String
        let date: Date
    }

    var active = ""
    private(set) var completed: [Completed] = []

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
