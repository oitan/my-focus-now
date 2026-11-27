import AppKit
import SwiftUI

@main
struct MyFocusNowApp: App {
    @NSApplicationDelegateAdaptor(FocusController.self) private var controller

    var body: some Scene {
        MenuBarExtra {
            FocusMenu(controller: controller)
        } label: {
            Image(nsImage: NotchIcon.menuBarImage)
                .accessibilityLabel("My Focus Now")
        }
        .menuBarExtraStyle(.window)
    }
}

@MainActor
final class FocusController: NSObject, NSApplicationDelegate, ObservableObject {
    @Published private(set) var tasks = FocusTasks()
    var task: String { tasks.active }
    @Published private(set) var paused = false

    private let defaults = UserDefaults.standard
    private let banner = NotchBanner()
    private var schedule = FocusSchedule()
    private var timer: Timer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        paused = defaults.bool(forKey: "paused")
        if let data = defaults.data(forKey: "focusTasks"),
           let saved = try? JSONDecoder().decode(FocusTasks.self, from: data) {
            tasks = saved
        } else if let data = defaults.data(forKey: "dailyFocus"),
                  let previous = try? JSONDecoder().decode(PreviousFocus.self, from: data) {
            tasks.active = previous.task
            persistTasks()
            defaults.removeObject(forKey: "dailyFocus")
        }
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
        let cleaned = FocusTasks.normalized(input)
        guard !cleaned.isEmpty else { return }
        tasks.active = cleaned
        persistTasks()
        if !paused {
            schedule.restart(at: ProcessInfo.processInfo.systemUptime)
            banner.show(task)
        }
    }

    func clear() {
        tasks.active = ""
        finishChange()
    }

    func markDone() {
        tasks.markDone(at: Date())
        finishChange()
    }

    private func finishChange() {
        persistTasks()
        schedule.stop()
        banner.hide()
    }

    private func persistTasks() {
        defaults.set(try? JSONEncoder().encode(tasks), forKey: "focusTasks")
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
        guard !task.isEmpty else { return }
        banner.show(task)
    }

    @objc private func tick() {
        if schedule.isDue(at: ProcessInfo.processInfo.systemUptime) {
            banner.show(task)
        }
    }
}

private struct PreviousFocus: Decodable {
    let task: String
}
