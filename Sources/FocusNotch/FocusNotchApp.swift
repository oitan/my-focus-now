import AppKit
import SwiftUI

@main
struct FocusNotchApp: App {
    @NSApplicationDelegateAdaptor(FocusController.self) private var controller

    var body: some Scene {
        MenuBarExtra("Focus Notch", systemImage: "scope") {
            FocusMenu(controller: controller)
        }
        .menuBarExtraStyle(.window)
    }
}

@MainActor
final class FocusController: NSObject, NSApplicationDelegate, ObservableObject {
    @Published private(set) var task = ""
    @Published private(set) var paused = false

    private let defaults = UserDefaults.standard
    private let banner = NotchBanner()
    private var schedule = FocusSchedule()
    private var timer: Timer?
    private var focus: DailyFocus?

    func applicationDidFinishLaunching(_ notification: Notification) {
        paused = defaults.bool(forKey: "paused")
        if let data = defaults.data(forKey: "dailyFocus") {
            focus = try? JSONDecoder().decode(DailyFocus.self, from: data)
        }
        refreshToday()
        if !paused && !task.isEmpty {
            schedule.restart(at: ProcessInfo.processInfo.systemUptime)
        }

        let timer = Timer(timeInterval: 1, target: self,
                          selector: #selector(tick), userInfo: nil, repeats: true)
        timer.tolerance = 0.1
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func save(_ input: String) {
        let cleaned = input.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        guard !cleaned.isEmpty else { return }
        let record = DailyFocus(task: String(cleaned.prefix(120)), day: Date())
        focus = record
        defaults.set(try? JSONEncoder().encode(record), forKey: "dailyFocus")
        task = record.task
        if !paused {
            schedule.restart(at: ProcessInfo.processInfo.systemUptime)
            banner.show(task)
        }
    }

    func clear() {
        focus = nil
        defaults.removeObject(forKey: "dailyFocus")
        refreshToday()
    }

    func togglePause() {
        paused.toggle()
        defaults.set(paused, forKey: "paused")
        if paused {
            schedule.stop()
            banner.hide()
        } else if !task.isEmpty {
            schedule.restart(at: ProcessInfo.processInfo.systemUptime)
        }
    }

    func showNow() {
        refreshToday()
        guard !task.isEmpty else { return }
        banner.show(task)
    }

    @objc private func tick() {
        refreshToday()
        if schedule.isDue(at: ProcessInfo.processInfo.systemUptime) {
            banner.show(task)
        }
    }

    private func refreshToday() {
        let current = focus?.taskForToday(at: Date()) ?? ""
        guard current != task else { return }
        task = current
        if task.isEmpty {
            schedule.stop()
            banner.hide()
        }
    }
}
