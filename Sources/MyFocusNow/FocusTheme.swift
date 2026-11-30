import SwiftUI

enum FocusTheme {
    static let royal = Color(red: 0.10, green: 0.25, blue: 0.78)
    static let azure = Color(red: 0.22, green: 0.54, blue: 0.98)
    static let frost = Color(red: 0.97, green: 0.96, blue: 1)
    private static let bannerBlue = Color(red: 0.16, green: 0.38, blue: 0.79)

    static let logoGradient = LinearGradient(colors: [azure, royal],
                                             startPoint: .top, endPoint: .bottom)
    static let bannerGradient = LinearGradient(colors: [bannerBlue, royal],
                                               startPoint: .top, endPoint: .bottom)
    static let expandingNotchGradient = LinearGradient(
        colors: [.black, royal.opacity(0.52)],
        startPoint: UnitPoint(x: 0.5, y: 0.58), endPoint: .bottom
    )

    static func accent(in appearance: ColorScheme) -> Color {
        appearance == .dark ? Color(red: 0.56, green: 0.73, blue: 1) : royal
    }

    static func surface(in appearance: ColorScheme) -> Color {
        appearance == .dark
            ? Color(red: 0.07, green: 0.10, blue: 0.18)
            : Color(red: 0.95, green: 0.97, blue: 1)
    }

    static func editor(in appearance: ColorScheme) -> Color {
        appearance == .dark
            ? Color(red: 0.11, green: 0.16, blue: 0.27)
            : Color(red: 0.99, green: 0.99, blue: 1)
    }
}
