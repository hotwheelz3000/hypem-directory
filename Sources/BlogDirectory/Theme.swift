import SwiftUI

enum Palette {
    static let green = Color(red: 0x84 / 255, green: 0xC4 / 255, blue: 0x42 / 255)
    static let darkGreen = Color(red: 0x4C / 255, green: 0x7E / 255, blue: 0x1E / 255)
    static let field = Color(white: 0.13)
    static let line = Color(white: 0.2)
    static let dim = Color(white: 0.62)
}

extension Font {
    enum Barlow: String {
        case regular = "Barlow-Regular"
        case medium = "Barlow-Medium"
        case semibold = "Barlow-SemiBold"
    }

    /// Barlow, scaling with the phone's text size setting.
    static func barlow(_ weight: Barlow, _ size: CGFloat, _ style: TextStyle = .body) -> Font {
        .custom(weight.rawValue, size: size, relativeTo: style)
    }
}
