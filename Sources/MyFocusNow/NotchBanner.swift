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
        let maximumWidth = min(attached ? notchWidth + 56 : 480, screen.frame.width - 32)
        let systemFont = NSFont.systemFont(ofSize: 15, weight: .semibold)
        let roundedFont = systemFont.fontDescriptor.withDesign(.rounded)
            .flatMap { NSFont(descriptor: $0, size: 15) } ?? systemFont
        let textWidth = (task as NSString).size(withAttributes: [
            .font: roundedFont
        ]).width
        let minimumWidth = attached ? notchWidth + 16 : 240
        let textAllowance: CGFloat = attached ? BannerContent.attachedTextAllowance : 64
        let width = min(maximumWidth, max(minimumWidth, ceil(textWidth) + textAllowance))
        let inset = attached ? notchHeight : 0
        let tabHeight: CGFloat
        if attached {
            let textView = NSHostingView(rootView: BannerContent.taskText(task)
                .fixedSize(horizontal: false, vertical: true)
                .frame(width: width - textAllowance))
            textView.safeAreaRegions = []
            tabHeight = max(40, ceil(textView.fittingSize.height) + 20)
        } else {
            tabHeight = 50
        }
        let content = BannerContent(
            task: task, width: width, notchWidth: attached ? notchWidth : 0,
            notchHeight: inset, tabHeight: tabHeight,
            presentation: presentation
        )
        let height = inset + content.tabHeight
        let hosting = NSHostingView(rootView: content)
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
    static let attachedTextAllowance: CGFloat = 52

    let task: String
    let width: CGFloat
    let notchWidth: CGFloat
    let notchHeight: CGFloat
    let tabHeight: CGFloat
    @ObservedObject var presentation: BannerPresentation

    private var attached: Bool { notchHeight > 0 }

    var body: some View {
        let expanded = presentation.expanded
        let upperRadius = expanded ? min(14, max(0, width - notchWidth) / 3) : 0
        let lowerRadius: CGFloat = expanded ? 22 : 0
        taskLine
            .frame(width: width - (attached ? Self.attachedTextAllowance : 36), height: tabHeight)
            .padding(.top, notchHeight)
            .opacity(expanded ? 1 : 0)
            .frame(width: expanded ? width : notchWidth,
                   height: notchHeight + (expanded ? tabHeight : 0),
                   alignment: .top)
            .clipped()
            .background {
                if attached {
                    ZStack {
                        Color.black
                        FocusTheme.expandingNotchGradient.opacity(expanded ? 1 : 0)
                    }
                    .clipShape(ExpandingNotchShape(upperRadius: upperRadius,
                                                   lowerRadius: lowerRadius))
                } else {
                    RoundedRectangle(cornerRadius: 18)
                        .fill(FocusTheme.bannerGradient)
                }
            }
            .frame(width: width, height: notchHeight + tabHeight, alignment: .top)
    }

    private var taskLine: some View {
        HStack(spacing: 10) {
            if !attached {
                NotchIcon()
                    .fill(FocusTheme.frost)
                    .frame(width: 15, height: 8)
                    .accessibilityHidden(true)
            }
            if attached {
                Self.taskText(task)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Self.taskText(task)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
        }
    }

    static func taskText(_ task: String) -> some View {
        Text(task)
            .font(.system(size: 15, weight: .semibold, design: .rounded))
            .foregroundStyle(FocusTheme.frost)
            .multilineTextAlignment(.center)
    }
}

private struct ExpandingNotchShape: Shape {
    var upperRadius: CGFloat
    var lowerRadius: CGFloat

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(upperRadius, lowerRadius) }
        set { (upperRadius, lowerRadius) = (newValue.first, newValue.second) }
    }

    func path(in rect: CGRect) -> Path {
        let radius = min(upperRadius, rect.width / 4, rect.height / 2)
        let body = rect.insetBy(dx: radius, dy: 0)
        let lowerBody = UnevenRoundedRectangle(
            bottomLeadingRadius: lowerRadius,
            bottomTrailingRadius: lowerRadius,
            style: .continuous
        ).path(in: body)

        guard radius > 0 else { return lowerBody }
        let join = Path { lip in
            lip.move(to: CGPoint(x: rect.minX, y: rect.minY))
            lip.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            lip.addCurve(to: CGPoint(x: body.maxX, y: rect.minY + radius),
                         control1: CGPoint(x: rect.maxX - radius * 0.72, y: rect.minY),
                         control2: CGPoint(x: body.maxX, y: rect.minY + radius * 0.28))
            lip.addLine(to: CGPoint(x: body.minX, y: rect.minY + radius))
            lip.addCurve(to: CGPoint(x: rect.minX, y: rect.minY),
                         control1: CGPoint(x: body.minX, y: rect.minY + radius * 0.28),
                         control2: CGPoint(x: rect.minX + radius * 0.72, y: rect.minY))
            lip.closeSubpath()
        }
        return lowerBody.union(join)
    }
}
