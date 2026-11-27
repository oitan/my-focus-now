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

private struct FocusMenu: View {
    @ObservedObject var controller: FocusController
    @State private var draft = ""
    @FocusState private var editing: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Today's focus")
                .font(.system(.title3, design: .rounded, weight: .semibold))

            TextField("Your one main task", text: $draft)
                .accessibilityLabel("Today's focus task")
                .focused($editing)
                .onSubmit(save)

            HStack {
                Text(controller.paused ? "Reminders paused" : "Every minute")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Save", action: save)
                    .buttonStyle(.borderedProminent)
                    .tint(Color(red: 0.35, green: 0.33, blue: 0.74))
                    .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                              || draft == controller.task)
            }

            Divider()

            VStack(spacing: 3) {
                action("Show now", icon: "rectangle.topthird.inset.filled", perform: controller.showNow)
                    .disabled(controller.task.isEmpty)
                action(controller.paused ? "Resume reminders" : "Pause reminders",
                       icon: controller.paused ? "play" : "pause", perform: controller.togglePause)
                action("Clear today's task", icon: "xmark") {
                    controller.clear()
                    draft = ""
                    editing = true
                }
                .disabled(controller.task.isEmpty)
                action("Quit Focus Notch", icon: "power") { NSApp.terminate(nil) }
                    .keyboardShortcut("q", modifiers: .command)
            }
        }
        .padding(18)
        .frame(width: 310)
        .onAppear {
            draft = controller.task
            editing = draft.isEmpty
        }
        .onChange(of: controller.task) { old, new in
            if draft == old { draft = new }
        }
    }

    private func save() {
        controller.save(draft)
        draft = controller.task
        editing = false
    }

    private func action(_ label: String, icon: String, perform: @escaping () -> Void) -> some View {
        Button(action: perform) {
            Label(label, systemImage: icon)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 3)
        }
        .buttonStyle(.borderless)
    }
}
