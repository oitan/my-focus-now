import AppKit
import SwiftUI

struct FocusMenu: View {
    @ObservedObject var controller: FocusController
    @State private var draft = ""
    @FocusState private var editing: Bool

    private var canSave: Bool {
        let task = draft.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        return !task.isEmpty && String(task.prefix(120)) != controller.task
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
                    .disabled(controller.task.isEmpty)
                    .controlSize(.regular)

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
            Text("Today’s focus")
                .font(.system(size: 23, weight: .semibold, design: .rounded))
                .tracking(-0.65)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            Menu {
                Button("Clear today’s task", role: .destructive) {
                    controller.clear()
                    draft = ""
                    editing = true
                }
                .disabled(controller.task.isEmpty)
                Divider()
                Button("Quit Focus Notch") { NSApp.terminate(nil) }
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
        TextField("What matters most today?", text: $draft, axis: .vertical)
            .textFieldStyle(.plain)
            .font(.system(size: 16, weight: .medium, design: .rounded))
            .lineSpacing(3)
            .lineLimit(2...4)
            .focused($editing)
            .accessibilityLabel("Today’s focus task")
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

    private func save() {
        guard canSave else { return }
        controller.save(draft)
        draft = controller.task
        editing = false
    }
}
