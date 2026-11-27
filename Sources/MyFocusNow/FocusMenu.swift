import AppKit
import SwiftUI

struct FocusMenu: View {
    @ObservedObject var controller: FocusController
    @State private var draft = ""
    @State private var showCompleted = false
    @FocusState private var editing: Bool

    private var canSave: Bool {
        let task = FocusTasks.normalized(draft)
        return !task.isEmpty && task != controller.task
    }

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 16) {
                header
                editor
                HStack {
                    Button(action: controller.showNow) {
                        Label("Show now", systemImage: "rectangle.topthird.inset.filled")
                    }
                    .fixedSize(horizontal: true, vertical: false)
                    .disabled(controller.task.isEmpty)
                    .controlSize(.regular)

                    Button("Mark done") {
                        controller.markDone()
                        if draft.isEmpty { editing = true }
                    }
                    .disabled(controller.task.isEmpty)
                    .help("Complete the active task")

                    Spacer()

                    Button("Save focus", action: save)
                        .buttonStyle(.borderedProminent)
                        .tint(.gray)
                        .disabled(!canSave)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 17)

            Divider()

            VStack(spacing: 0) {
                Button {
                    showCompleted.toggle()
                } label: {
                    HStack {
                        Image(systemName: showCompleted ? "chevron.down" : "chevron.right")
                            .font(.system(size: 10, weight: .semibold))
                            .frame(width: 10)
                            .accessibilityHidden(true)
                        Text("Completed")
                        Spacer()
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 11)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityValue(showCompleted ? "Expanded" : "Collapsed")

                if showCompleted {
                    completedTasks
                        .padding(.horizontal, 20)
                        .padding(.bottom, 11)
                }
            }

            Divider()

            HStack {
                Label("Remind me every minute", systemImage: "bell")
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
                .tint(.gray)
                .controlSize(.small)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 13)
            .background(.primary.opacity(0.035))
        }
        .frame(width: 354)
        .onAppear {
            draft = controller.task
            editing = draft.isEmpty
        }
        .onChange(of: controller.task) { old, new in
            if draft == old { draft = new }
        }
    }

    private var header: some View {
        HStack {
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
                Button("Quit My Focus Now") { NSApp.terminate(nil) }
                    .keyboardShortcut("q", modifiers: .command)
            } label: {
                Image(systemName: "ellipsis.circle")
                    .font(.system(size: 17))
                    .foregroundStyle(.secondary)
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
            .background(.primary.opacity(0.045),
                        in: RoundedRectangle(cornerRadius: 13))
            .overlay {
                RoundedRectangle(cornerRadius: 13)
                    .strokeBorder(.primary.opacity(editing ? 0.35 : 0.12))
                    .allowsHitTesting(false)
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
                            VStack(alignment: .leading, spacing: 3) {
                                Text(item.task)
                                    .font(.system(size: 13, weight: .medium))
                                    .fixedSize(horizontal: false, vertical: true)
                                Text(item.date.formatted(date: .abbreviated, time: .shortened))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .padding(.trailing, 8)
                }
                .frame(height: min(CGFloat(controller.tasks.completed.count) * 60, 168))
            }
        }
        .padding(.top, 9)
    }

    private func save() {
        guard canSave else { return }
        controller.save(draft)
        draft = controller.task
        editing = false
    }
}
