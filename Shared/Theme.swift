import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255)
    }
    static let night = Color(hex: 0x0D0A30)
    static let card = Color(hex: 0x1B1650)
    static let chip = Color(hex: 0x231C5C)
    static let widgetBack = Color(hex: 0x17124A)
    static let line = Color(hex: 0x2F286E)
    static let ink = Color(hex: 0xEEF1FF)
    static let soft = Color(hex: 0xA9B2D8)
}

extension Font {
    enum SoraWeight: String { case regular = "Sora-Regular", semibold = "Sora-SemiBold", bold = "Sora-Bold" }

    /// App text. Grows with the person's text size setting.
    static func sora(_ size: CGFloat, _ weight: SoraWeight = .regular, relativeTo style: TextStyle = .body) -> Font {
        .custom(weight.rawValue, size: size, relativeTo: style)
    }
    /// Widget text. Sized to the widget, so it does not grow.
    static func soraFixed(_ size: CGFloat, _ weight: SoraWeight = .semibold) -> Font {
        .custom(weight.rawValue, fixedSize: size)
    }
}

/// The six colors a person can pick.
enum Glow: String, Codable, CaseIterable, Identifiable {
    case pink, orange, violet, sky, mint, white

    var id: String { rawValue }
    var name: String { rawValue.capitalized }

    var hex: UInt32 {
        switch self {
        case .pink: 0xFF4FA0
        case .orange: 0xFF9A4A
        case .violet: 0x7A5CFF
        case .sky: 0x38D6FF
        case .mint: 0x33D6A6
        case .white: 0xEEF1FF
        }
    }
    /// The second color of the gradient.
    var partner: UInt32 {
        switch self {
        case .pink: 0xFF9A4A
        case .orange: 0xFF4F7B
        case .violet: 0xF02C8C
        case .sky: 0x7A5CFF
        case .mint: 0x38D6FF
        case .white: 0xA9B2D8
        }
    }
    /// The two colors behind the name, dark enough for white letters.
    var nameColors: (UInt32, UInt32) {
        switch self {
        case .pink: (0xF02C8C, 0xE0452B)
        case .orange: (0xE8622A, 0xB83280)
        case .violet: (0x6A2CF5, 0xF02C8C)
        case .sky: (0x2F5BF0, 0x0E86C4)
        case .mint: (0x0B7F6B, 0x1D5FBF)
        case .white: (0x5A639C, 0x2C2766)
        }
    }
    var color: Color { Color(hex: hex) }
    var gradient: LinearGradient {
        LinearGradient(colors: [Color(hex: partner), color], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}
