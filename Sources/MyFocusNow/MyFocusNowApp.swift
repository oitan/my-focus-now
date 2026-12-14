import AppKit
import SwiftUI

@main
enum MyFocusNowApp {
    @MainActor
    static func main() {
        let app = NSApplication.shared
        let controller = FocusController()
        app.setActivationPolicy(.accessory)
        let mainMenu = NSMenu()
        let editItem = NSMenuItem()
        let editMenu = NSMenu(title: "Edit")
        editMenu.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        let redoItem = editMenu.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "z")
        redoItem.keyEquivalentModifierMask = [.command, .shift]
        editMenu.addItem(.separator())
        editMenu.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editItem.submenu = editMenu
        mainMenu.addItem(editItem)
        app.mainMenu = mainMenu
        app.delegate = controller
        withExtendedLifetime(controller) { app.run() }
    }
}

@MainActor
final class FocusController: NSObject, NSApplicationDelegate, NSPopoverDelegate, ObservableObject {
    @Published private(set) var tasks = FocusTasks()
    var task: String { tasks.active }
    @Published private(set) var paused = false
    let updater = AppUpdater()

    private let defaults = UserDefaults.standard
    private let banner = NotchBanner()
    private let popover = NSPopover()
    var popoverWindow: NSWindow? { popover.contentViewController?.view.window }
    private var statusItem: NSStatusItem?
    private var popoverTopLeft: NSPoint?
    private var localClickMonitor: Any?
    private var globalClickMonitor: Any?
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

        let hosting = NSHostingController(rootView: FocusMenu(controller: self, updater: updater))
        hosting.sizingOptions = [.preferredContentSize]
        popover.contentViewController = hosting
        popover.behavior = .transient
        popover.delegate = self
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NotchIcon.menuBarImage
        item.button?.setAccessibilityLabel("My Focus Now")
        item.button?.target = self
        item.button?.action = #selector(togglePopover)
        statusItem = item

        let timer = Timer(timeInterval: 1, target: self,
                          selector: #selector(tick), userInfo: nil, repeats: true)
        timer.tolerance = 0.1
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
        Task { await updater.runDailyChecks() }
    }

    @objc private func togglePopover() {
        guard let button = statusItem?.button else { return }
        if popover.isShown {
            popover.performClose(nil)
        } else {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        }
    }

    func popoverDidShow(_ notification: Notification) {
        let mouseDownEvents: NSEvent.EventTypeMask = [.leftMouseDown, .rightMouseDown, .otherMouseDown]
        localClickMonitor = NSEvent.addLocalMonitorForEvents(matching: mouseDownEvents) { [weak self] event in
            if let self, let window = event.window,
               window !== popoverWindow, window !== statusItem?.button?.window {
                popover.performClose(nil)
            }
            return event
        }
        globalClickMonitor = NSEvent.addGlobalMonitorForEvents(matching: mouseDownEvents) { [weak self] _ in
            self?.popover.performClose(nil)
        }

        guard let window = popover.contentViewController?.view.window,
              let button = statusItem?.button, let statusWindow = button.window,
              let screen = statusWindow.screen else { return }
        let buttonFrame = statusWindow.convertToScreen(button.convert(button.bounds, to: nil))
        let visible = screen.visibleFrame
        let left = max(visible.minX, min(buttonFrame.midX - window.frame.width / 2,
                                         visible.maxX - window.frame.width))
        popoverTopLeft = NSPoint(x: left, y: window.frame.maxY)
        NotificationCenter.default.addObserver(
            self, selector: #selector(restorePopoverAnchor(_:)),
            name: NSWindow.didResizeNotification, object: window
        )
        NotificationCenter.default.addObserver(
            self, selector: #selector(restorePopoverAnchor(_:)),
            name: NSWindow.didMoveNotification, object: window
        )
        positionPopover(window)
    }

    func popoverDidClose(_ notification: Notification) {
        if let localClickMonitor { NSEvent.removeMonitor(localClickMonitor) }
        if let globalClickMonitor { NSEvent.removeMonitor(globalClickMonitor) }
        localClickMonitor = nil
        globalClickMonitor = nil
        NotificationCenter.default.removeObserver(self, name: NSWindow.didResizeNotification, object: nil)
        NotificationCenter.default.removeObserver(self, name: NSWindow.didMoveNotification, object: nil)
        popoverTopLeft = nil
    }

    @objc private func restorePopoverAnchor(_ notification: Notification) {
        guard let window = notification.object as? NSWindow else { return }
        positionPopover(window)
    }

    private func positionPopover(_ window: NSWindow) {
        DispatchQueue.main.async { [weak self, weak window] in
            guard let self, let window, popover.isShown, let popoverTopLeft,
                  window === popover.contentViewController?.view.window else { return }
            let frame = window.frame
            guard abs(frame.minX - popoverTopLeft.x) >= 1 ||
                  abs(frame.maxY - popoverTopLeft.y) >= 1 else { return }
            window.setFrameTopLeftPoint(popoverTopLeft)
        }
    }

    func putAway() {
        tasks.putAway()
        finishChange()
    }

    func addSaved(_ input: String) {
        let task = FocusTasks.normalized(input)
        guard !task.isEmpty else { return }
        tasks.addSaved(task)
        persistTasks()
    }

    func resume(_ id: UUID) {
        guard tasks.resume(id) else { return }
        startFocus()
    }

    func markSavedDone(_ id: UUID) {
        tasks.markSavedDone(id, at: Date())
        persistTasks()
    }

    func removeSaved(_ id: UUID) {
        tasks.removeSaved(id)
        persistTasks()
    }

    func save(_ input: String) {
        let cleaned = FocusTasks.normalized(input)
        guard !cleaned.isEmpty else { return }
        tasks.active = cleaned
        startFocus()
    }

    private func startFocus() {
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
