import Foundation

struct DailyFocus: Codable {
    let task: String
    let day: Date

    func taskForToday(at now: Date, calendar: Calendar = .current) -> String? {
        calendar.isDate(day, inSameDayAs: now) ? task : nil
    }
}

struct FocusSchedule {
    static let interval: TimeInterval = 60
    static let bannerDuration: TimeInterval = 5

    private var nextReminder: TimeInterval?

    mutating func restart(at uptime: TimeInterval) {
        nextReminder = uptime + Self.interval
    }

    mutating func stop() {
        nextReminder = nil
    }

    mutating func isDue(at uptime: TimeInterval) -> Bool {
        guard let nextReminder, uptime >= nextReminder else { return false }
        restart(at: uptime)
        return true
    }
}
