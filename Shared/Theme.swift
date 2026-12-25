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

extension Text {
    /// Moves letters closer together. Arabic letters join up, so there it would tear words apart.
    func tight(_ by: CGFloat) -> Text { tracking(Bundle.main.preferredLocalizations.first?.hasPrefix("ar") == true ? 0 : by) }
}

extension Glow {
    var color: Color { Color(hex: hex) }
    var gradient: LinearGradient {
        LinearGradient(colors: [Color(hex: partner), color], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}
