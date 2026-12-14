import AppKit
import SwiftUI

struct FocusMenu: View {
    private enum TaskSection { case saved, completed }

    @ObservedObject var controller: FocusController
    @ObservedObject var updater: AppUpdater
    @Environment(\.colorScheme) private var appearance
    @State private var draft = ""
    @State private var savedDraft = ""
    @State private var expandedSection: TaskSection?
    @State private var savedTasksHeight: CGFloat = 168
    @State private var saveKeyMonitor: Any?
    @FocusState private var editing: Bool

    private var accent: Color { FocusTheme.accent(in: appearance) }

    private var canSave: Bool {
        let task = FocusTasks.normalized(draft)
        return !task.isEmpty && task != controller.task
    }

    private var canAddSaved: Bool { !FocusTasks.normalized(savedDraft).isEmpty }

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 16) {
                header
                editor
                HStack {
                    Button("Show", action: controller.showNow)
                    .fixedSize(horizontal: true, vertical: false)
                    .disabled(controller.task.isEmpty)
                    .controlSize(.regular)
                    .help("Show now")

                    Button("Mark done") {
                        controller.markDone()
                        if draft.isEmpty { editing = true }
                    }
                    .disabled(controller.task.isEmpty)
                    .help("Complete the active task")

                    Button("Put Away") {
                        controller.putAway()
                        expandedSection = .saved
                        editing = true
                    }
                    .disabled(controller.task.isEmpty)
                    .help("Save the active task to resume later")

                    Spacer()

                    Button("Save", action: save)
                        .buttonStyle(.borderedProminent)
                        .tint(FocusTheme.royal)
                        .disabled(!canSave)
                        .help("Save (Command-Return)")
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 17)

            separator

            taskSection("Put Away", section: .saved) {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 8) {
                        TextField("New saved task", text: $savedDraft)
                            .textFieldStyle(.roundedBorder)
                            .onSubmit(addSaved)
                        Button("Add", action: addSaved)
                            .disabled(!canAddSaved)
                    }
                    savedTasks
                }
            }

            separator

            taskSection("Completed", section: .completed) {
                completedTasks
            }

            separator

            HStack {
                Label {
                    Text("Remind me every minute")
                } icon: {
                    Image(systemName: "bell")
                        .foregroundStyle(accent)
                }
                .font(.system(size: 12, weight: .medium))
                .accessibilityHidden(true)
                Spacer()
                Toggle("Remind me every minute", isOn: Binding(
                    get: { !controller.paused },
                    set: { enabled in
                        if enabled == controller.paused { controller.togglePause() }
                    }
                ))
                .labelsHidden()
                .toggleStyle(.switch)
                .tint(FocusTheme.royal)
                .controlSize(.small)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 13)
            .background(accent.opacity(0.06))
        }
        .frame(width: 354)
        .fixedSize(horizontal: false, vertical: true)
        .tint(accent)
        .onAppear {
            draft = controller.task
            editing = draft.isEmpty
            saveKeyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
                guard editing, let window = controller.popoverWindow, event.window === window,
                      event.modifierFlags.intersection([.command, .shift, .control, .option]) == .command,
                      event.charactersIgnoringModifiers == "\r" || event.charactersIgnoringModifiers == "\u{3}"
                else { return event }
                save()
                return nil
            }
        }
        .onDisappear {
            if let saveKeyMonitor { NSEvent.removeMonitor(saveKeyMonitor) }
            saveKeyMonitor = nil
        }
        .onChange(of: controller.task) { old, new in
            if draft == old { draft = new }
        }
    }

    private var separator: some View {
        Rectangle()
            .fill(accent.opacity(0.15))
            .frame(height: 1)
    }

    private func taskSection<Content: View>(
        _ title: String, section: TaskSection, @ViewBuilder content: () -> Content
    ) -> some View {
        let expanded = expandedSection == section
        return VStack(spacing: 0) {
            Button {
                expandedSection = expanded ? nil : section
            } label: {
                HStack {
                    Image(systemName: expanded ? "chevron.down" : "chevron.right")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(accent)
                        .frame(width: 10)
                        .accessibilityHidden(true)
                    Text(title)
                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 11)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(expanded ? "Expanded" : "Collapsed")

            if expanded {
                content()
                    .padding(.horizontal, 20)
                    .padding(.vertical, 9)
            }
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            NotchIcon()
                .fill(FocusTheme.frost)
                .frame(width: 17, height: 8.5)
                .frame(width: 32, height: 32)
                .background(FocusTheme.logoGradient, in: RoundedRectangle(cornerRadius: 8))
                .accessibilityHidden(true)
            Text("My Focus Now")
                .font(.system(size: 23, weight: .semibold, design: .rounded))
                .tracking(-0.65)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            Menu {
                Button("Clear active task", role: .destructive) {
                    controller.clear()
                    draft = ""
                    editing = true
                }
                .disabled(controller.task.isEmpty)
                Divider()
                Button("Check for Updates…") {
                    Task { await updater.check() }
                }
                .disabled(updater.isChecking)
                Button("Quit My Focus Now") { NSApp.terminate(nil) }
                    .keyboardShortcut("q", modifiers: .command)
            } label: {
                Image(systemName: "ellipsis.circle")
                    .font(.system(size: 17))
                    .foregroundStyle(accent)
                    .frame(width: 28, height: 28)
            }
            .menuIndicator(.hidden)
            .menuStyle(.borderlessButton)
            .fixedSize()
            .accessibilityLabel("More actions")
        }
    }

    private var editor: some View {
        TextField("What are you focusing on?", text: $draft, axis: .vertical)
            .textFieldStyle(.plain)
            .font(.system(size: 16, weight: .medium, design: .rounded))
            .lineSpacing(3)
            .lineLimit(2...4)
            .focused($editing)
            .accessibilityLabel("Active focus task")
            .padding(14)
            .frame(minHeight: 78, alignment: .topLeading)
            .background(FocusTheme.editor(in: appearance),
                        in: RoundedRectangle(cornerRadius: 13))
            .overlay {
                RoundedRectangle(cornerRadius: 13)
                    .strokeBorder(accent.opacity(editing ? 0.85 : 0.20),
                                  lineWidth: editing ? 2 : 1)
                    .allowsHitTesting(false)
            }
    }

    private var savedTasks: some View {
        Group {
            if controller.tasks.saved.isEmpty {
                Text("No tasks put away yet.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                ScrollView {
                    VStack(spacing: 10) {
                        ForEach(controller.tasks.saved) { item in
                            HStack(spacing: 8) {
                                Text(item.task)
                                    .font(.system(size: 13, weight: .medium, design: .rounded))
                                    .fixedSize(horizontal: false, vertical: true)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                Button {
                                    controller.resume(item.id)
                                    draft = controller.task
                                    editing = false
                                } label: {
                                    Label("Resume", systemImage: "play.fill")
                                        .labelStyle(.iconOnly)
                                }
                                .fixedSize()
                                .disabled(canSave)
                                .help(canSave ? "Save or clear your draft first" : "Resume this task")
                                Button {
                                    controller.markSavedDone(item.id)
                                } label: {
                                    Label("Mark done", systemImage: "checkmark")
                                        .labelStyle(.iconOnly)
                                }
                                .fixedSize()
                                .help("Mark done")
                                Button(role: .destructive) {
                                    controller.removeSaved(item.id)
                                } label: {
                                    Label("Remove", systemImage: "xmark")
                                        .labelStyle(.iconOnly)
                                }
                                .fixedSize()
                                .help("Remove this saved task")
                            }
                            .padding(9)
                            .background(accent.opacity(0.07), in: RoundedRectangle(cornerRadius: 9))
                        }
                    }
                    .padding(.trailing, 8)
                    .onGeometryChange(for: CGFloat.self) { geometry in
                        min(ceil(geometry.size.height), 168)
                    } action: { height in
                        savedTasksHeight = height
                    }
                }
                .frame(height: savedTasksHeight)
            }
        }
    }

    private var completedTasks: some View {
        Group {
            if controller.tasks.completed.isEmpty {
                Text("No completed tasks yet.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 10) {
                        ForEach(controller.tasks.completed) { item in
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(accent)
                                    .accessibilityHidden(true)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(item.task)
                                        .font(.system(size: 13, weight: .medium, design: .rounded))
                                        .fixedSize(horizontal: false, vertical: true)
                                    Text(item.date.formatted(date: .abbreviated, time: .shortened))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(9)
                            .background(accent.opacity(0.07), in: RoundedRectangle(cornerRadius: 9))
                        }
                    }
                    .padding(.trailing, 8)
                }
                .frame(height: min(CGFloat(controller.tasks.completed.count) * 60, 168))
            }
        }
    }

    private func save() {
        guard canSave else { return }
        controller.save(draft)
        draft = controller.task
        editing = false
    }

    private func addSaved() {
        guard canAddSaved else { return }
        controller.addSaved(savedDraft)
        savedDraft = ""
    }
}
