import AppKit
import SwiftUI

@MainActor
final class NotchBanner {
    private let panel: NSPanel
    private var dismissal: Task<Void, Never>?

    init() {
        panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                        backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.ignoresMouseEvents = true
        panel.hidesOnDeactivate = false
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
    }

    func show(_ task: String) {
        guard let screen = NSScreen.screens.first(where: { $0.frame.contains(NSEvent.mouseLocation) })
                ?? NSScreen.main else { return }
        dismissal?.cancel()

        let notched = screen.safeAreaInsets.top > 0
        let top = notched ? screen.frame.maxY - screen.safeAreaInsets.top : screen.visibleFrame.maxY - 8
        let notchWidth: CGFloat
        if let left = screen.auxiliaryTopLeftArea, let right = screen.auxiliaryTopRightArea {
            notchWidth = right.minX - left.maxX
        } else {
            notchWidth = 0
        }

        let maximumWidth = min(480, screen.frame.width - 32)
        let textWidth = (task as NSString).size(withAttributes: [
            .font: NSFont.systemFont(ofSize: 15, weight: .semibold)
        ]).width
        let width = min(maximumWidth, max(240, notchWidth + 36, ceil(textWidth) + 64))
        let height: CGFloat = 48
        panel.contentView = NSHostingView(rootView: BannerContent(task: task, notched: notched))
        panel.setFrame(NSRect(x: screen.frame.midX - width / 2, y: top - height,
                              width: width, height: height), display: true)
        panel.alphaValue = 1
        panel.orderFrontRegardless()

        dismissal = Task { [weak self] in
            try? await Task.sleep(for: .seconds(FocusSchedule.bannerDuration))
            guard !Task.isCancelled else { return }
            if !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
                self?.fadeOut()
                try? await Task.sleep(for: .milliseconds(220))
                guard !Task.isCancelled else { return }
            }
            self?.hide()
        }
    }

    func hide() {
        dismissal?.cancel()
        panel.orderOut(nil)
    }

    private func fadeOut() {
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.22
            panel.animator().alphaValue = 0
        }
    }
}

private struct BannerContent: View {
    let task: String
    let notched: Bool

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "scope")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Color(red: 0.73, green: 0.70, blue: 1))
                .accessibilityHidden(true)
            Text(task)
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(Color(red: 0.97, green: 0.96, blue: 1))
                .lineLimit(1)
                .truncationMode(.tail)
        }
        .padding(.horizontal, 18)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.black, in: UnevenRoundedRectangle(
            topLeadingRadius: notched ? 8 : 17, bottomLeadingRadius: 17,
            bottomTrailingRadius: 17, topTrailingRadius: notched ? 8 : 17
        ))
    }
}
