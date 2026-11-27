import AppKit
import SwiftUI

struct NotchIcon: Shape {
    func path(in rect: CGRect) -> Path {
        let radius = min(rect.height, rect.width / 3) * 0.58
        let left = rect.minX
        let right = rect.maxX
        let top = rect.minY
        let bottom = rect.maxY

        return Path { path in
            path.move(to: CGPoint(x: left, y: top))
            path.addLine(to: CGPoint(x: right, y: top))
            path.addLine(to: CGPoint(x: right, y: bottom - radius))
            path.addQuadCurve(to: CGPoint(x: right - radius, y: bottom),
                              control: CGPoint(x: right, y: bottom))
            path.addLine(to: CGPoint(x: left + radius, y: bottom))
            path.addQuadCurve(to: CGPoint(x: left, y: bottom - radius),
                              control: CGPoint(x: left, y: bottom))
            path.closeSubpath()
        }
    }

    static let menuBarImage: NSImage = {
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: true) { _ in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            let rect = CGRect(x: 1, y: 5, width: 16, height: 8)
            context.setFillColor(NSColor.black.cgColor)
            context.addPath(NotchIcon().path(in: rect).cgPath)
            context.fillPath()
            return true
        }
        image.isTemplate = true
        return image
    }()
}
