import AppKit
import SwiftUI

@MainActor
final class NotchBanner {
    private let panel: NSPanel
    private let presentation = BannerPresentation()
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
        let screens = NSScreen.screens
        let pointerScreen = screens.first { $0.frame.contains(NSEvent.mouseLocation) }
        let screen = [pointerScreen, NSScreen.main].compactMap { $0 }
            .first { $0.safeAreaInsets.top > 0 }
            ?? screens.first { $0.safeAreaInsets.top > 0 }
            ?? pointerScreen ?? NSScreen.main
        guard let screen else { return }
        dismissal?.cancel()

        let notchHeight = screen.safeAreaInsets.top
        let notchWidth: CGFloat
        if let left = screen.auxiliaryTopLeftArea, let right = screen.auxiliaryTopRightArea {
            notchWidth = right.minX - left.maxX
        } else {
            notchWidth = 0
        }

        let attached = notchHeight > 0 && notchWidth > 0
        let top = attached ? screen.frame.maxY : screen.visibleFrame.maxY - 8
        let maximumWidth = min(480, screen.frame.width - 32)
        let textWidth = (task as NSString).size(withAttributes: [
            .font: NSFont.systemFont(ofSize: 15, weight: .semibold)
        ]).width
        let width = min(maximumWidth, max(240, notchWidth + 44, ceil(textWidth) + 64))
        let inset = attached ? notchHeight : 0
        let height = inset + 50
        let hosting = NSHostingView(rootView: BannerContent(
            task: task, width: width, notchWidth: attached ? notchWidth : 0,
            notchHeight: inset, presentation: presentation
        ))
        hosting.safeAreaRegions = []
        presentation.expanded = false
        panel.contentView = hosting
        panel.setFrame(NSRect(x: screen.frame.midX - width / 2, y: top - height,
                              width: width, height: height), display: true)
        panel.orderFrontRegardless()

        dismissal = Task { [weak self] in
            guard let presentation = self?.presentation else { return }
            let reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
            if !reduceMotion {
                // Let the collapsed shape render before stretching it below the cutout.
                try? await Task.sleep(for: .milliseconds(30))
                guard !Task.isCancelled else { return }
            }
            let animation: Animation? = reduceMotion ? nil : .easeInOut(duration: 0.24)
            withAnimation(animation) { presentation.expanded = true }
            try? await Task.sleep(for: .seconds(FocusSchedule.bannerDuration))
            guard !Task.isCancelled else { return }
            withAnimation(animation) { presentation.expanded = false }
            if !reduceMotion {
                try? await Task.sleep(for: .milliseconds(240))
                guard !Task.isCancelled else { return }
            }
            self?.hide()
        }
    }

    func hide() {
        dismissal?.cancel()
        dismissal = nil
        panel.orderOut(nil)
    }
}

@MainActor
private final class BannerPresentation: ObservableObject {
    @Published var expanded = false
}

private struct BannerContent: View {
    let task: String
    let width: CGFloat
    let notchWidth: CGFloat
    let notchHeight: CGFloat
    @ObservedObject var presentation: BannerPresentation

    var body: some View {
        let expanded = presentation.expanded
        VStack(spacing: 0) {
            if notchHeight > 0 {
                Rectangle()
                    .fill(.black)
                    .frame(width: notchWidth, height: notchHeight)
            }
            taskLine
                .frame(width: width - 36, height: 50)
                .opacity(expanded ? 1 : 0)
                .frame(width: expanded ? width : notchWidth, height: expanded ? 50 : 0,
                       alignment: .top)
                .background {
                    if notchHeight > 0 {
                        NotchShoulders(stemWidth: notchWidth).fill(.black)
                    } else {
                        RoundedRectangle(cornerRadius: 18).fill(.black)
                    }
                }
                .clipped()
        }
        .frame(width: width, height: notchHeight + 50, alignment: .top)
    }

    private var taskLine: some View {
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
    }
}

private struct NotchShoulders: Shape {
    let stemWidth: CGFloat

    func path(in rect: CGRect) -> Path {
        let round = min(18, rect.height / 2, rect.width / 4)
        let shoulder = max(0, (rect.width - stemWidth) / 2)
        let shoulderHeight = min(12, round)
        return Path { path in
            path.move(to: CGPoint(x: shoulder, y: 0))
            path.addLine(to: CGPoint(x: rect.width - shoulder, y: 0))
            path.addCurve(to: CGPoint(x: rect.width, y: shoulderHeight),
                          control1: CGPoint(x: rect.width - shoulder / 3, y: 0),
                          control2: CGPoint(x: rect.width, y: shoulderHeight / 3))
            path.addLine(to: CGPoint(x: rect.width, y: rect.height - round))
            path.addQuadCurve(to: CGPoint(x: rect.width - round, y: rect.height),
                              control: CGPoint(x: rect.width, y: rect.height))
            path.addLine(to: CGPoint(x: round, y: rect.height))
            path.addQuadCurve(to: CGPoint(x: 0, y: rect.height - round),
                              control: CGPoint(x: 0, y: rect.height))
            path.addLine(to: CGPoint(x: 0, y: shoulderHeight))
            path.addCurve(to: CGPoint(x: shoulder, y: 0),
                          control1: CGPoint(x: 0, y: shoulderHeight / 3),
                          control2: CGPoint(x: shoulder / 3, y: 0))
            path.closeSubpath()
        }
    }
}
