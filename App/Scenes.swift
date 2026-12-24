import UIKit

/// Draws a scene in parts of its width, so it looks the same at every size. 0, 0 is the top left and 1, 1 the bottom right.
private struct Pen {
    let context: CGContext
    let side: CGFloat
    private static let space = CGColorSpaceCreateDeviceRGB()

    func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
        UIColor(red: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: alpha).cgColor
    }
    func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * side, y: y * side) }

    func fill(_ hex: UInt32) { box(0, 0, 1, 1, hex) }

    func box(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, _ hex: UInt32, _ alpha: CGFloat = 1) {
        context.setFillColor(color(hex, alpha))
        context.fill(CGRect(x: x * side, y: y * side, width: width * side, height: height * side))
    }
    /// Colors from top to bottom, across the whole width.
    func fade(_ colors: [UInt32], from top: CGFloat, to bottom: CGFloat) {
        guard let gradient = CGGradient(colorsSpace: Self.space, colors: colors.map { color($0) } as CFArray, locations: nil) else { return }
        context.saveGState()
        context.clip(to: CGRect(x: 0, y: top * side, width: side, height: (bottom - top) * side + 1))
        context.drawLinearGradient(gradient, start: point(0, top), end: point(0, bottom), options: [.drawsAfterEndLocation])
        context.restoreGState()
    }
    func light(_ hex: UInt32, _ alpha: CGFloat, _ x: CGFloat, _ y: CGFloat, _ radius: CGFloat, tall: CGFloat = 1) {
        let colors = [color(hex, alpha), color(hex, alpha * 0.45), color(hex, 0)] as CFArray
        guard let gradient = CGGradient(colorsSpace: Self.space, colors: colors, locations: [0, 0.5, 1]) else { return }
        context.saveGState()
        context.translateBy(x: x * side, y: y * side)
        context.scaleBy(x: 1, y: tall)
        context.drawRadialGradient(gradient, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: radius * side, options: [])
        context.restoreGState()
    }
    func dot(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat, _ hex: UInt32, _ alpha: CGFloat = 1) {
        context.setFillColor(color(hex, alpha))
        context.fillEllipse(in: CGRect(x: (x - radius) * side, y: (y - radius) * side, width: radius * 2 * side, height: radius * 2 * side))
    }
    func shape(_ points: [(CGFloat, CGFloat)], _ hex: UInt32) {
        context.addLines(between: points.map { point($0.0, $0.1) })
        context.closePath()
        context.setFillColor(color(hex))
        context.fillPath()
    }
    func line(_ x: CGFloat, _ y: CGFloat, to endX: CGFloat, _ endY: CGFloat, _ hex: UInt32, _ alpha: CGFloat, width: CGFloat) {
        context.setStrokeColor(color(hex, alpha))
        context.setLineWidth(width * side)
        context.setLineCap(.round)
        context.strokeLineSegments(between: [point(x, y), point(endX, endY)])
    }
    func stars(_ count: Int, to bottom: CGFloat, _ random: () -> CGFloat) {
        for _ in 0..<count { dot(random(), random() * bottom, 0.001 + random() * 0.002, 0xFFFFFF, 0.3 + random() * 0.6) }
    }
}

/// The same row of numbers every time, so a scene never changes between two drawings.
private func dice(_ seed: UInt64) -> () -> CGFloat {
    var value = seed
    return {
        value = (value * 1_103_515_245 + 12345) & 0x7FFF_FFFF
        return CGFloat(value >> 8) / 8_388_608
    }
}

extension Backdrop {
    /// Where the floor starts.
    private static let floor: CGFloat = 0.64

    /// The light on the edge of the car. The night scene uses the person's own glow color.
    func rim(_ glow: Glow) -> UInt32 {
        switch self {
        case .night: glow.hex
        case .aurora: 0x2BF0A0
        case .rain: 0xFF9A4A
        case .grid: 0xFF4FD0
        case .dusk: 0xFFC26B
        case .coast: 0xBFE4FF
        case .tunnel: 0x7FE6FF
        }
    }

    func draw(glow: Glow, in context: CGContext, side: CGFloat) {
        let pen = Pen(context: context, side: side)
        context.saveGState()
        context.clip(to: CGRect(x: 0, y: 0, width: side, height: side))
        switch self {
        case .night: drawNight(pen, glow)
        case .aurora: drawAurora(pen)
        case .rain: drawRain(pen)
        case .grid: drawGrid(pen)
        case .dusk: drawDusk(pen)
        case .coast: drawCoast(pen)
        case .tunnel: drawTunnel(pen)
        }
        context.restoreGState()
    }

    private func drawNight(_ pen: Pen, _ glow: Glow) {
        pen.fill(0x120C40)
        pen.light(0x6028E6, 0.9, 0.5, 0.22, 0.75)
        pen.light(glow.hex, 0.95, 0.25, 0.5, 0.62)
        pen.light(glow.partner, 0.95, 0.85, 0.56, 0.5)
        // The floor: the same light, much darker.
        let dark = [pen.color(0x0C0928, 0.72), pen.color(0x0C0928)] as CFArray
        guard let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: dark, locations: nil) else { return }
        pen.context.clip(to: CGRect(x: 0, y: Self.floor * pen.side, width: pen.side, height: pen.side))
        pen.context.drawLinearGradient(gradient, start: pen.point(0, Self.floor), end: pen.point(0, 1), options: [])
    }

    private func drawAurora(_ pen: Pen) {
        pen.fade([0x050B26, 0x0B2A4A, 0x11645F], from: 0, to: Self.floor)
        pen.stars(46, to: 0.45, dice(7))
        for index in 0..<26 {
            let part = CGFloat(index) / 25
            let color: UInt32 = index % 7 == 3 ? 0x7A5CFF : index % 3 == 0 ? 0x25D0E8 : 0x2BF0A0
            pen.light(color, 0.34, -0.02 + part * 1.04, 0.27 + sin(part * 5.2) * 0.09, 0.07, tall: 3.4)
        }
        pen.light(0x2BF0A0, 0.5, 0.3, 0.6, 0.5, tall: 0.35)
        pen.light(0x7A5CFF, 0.45, 0.85, 0.6, 0.4, tall: 0.35)
        pen.shape([(0, 0.64), (0, 0.545), (0.12, 0.49), (0.22, 0.55), (0.34, 0.505), (0.47, 0.575), (0.6, 0.53),
                   (0.74, 0.47), (0.86, 0.54), (1, 0.5), (1, 0.64)], 0x07152B)
        pen.fade([0x0B3B45, 0x061226, 0x040A1A], from: Self.floor, to: 1)
        pen.light(0x2BF0A0, 0.35, 0.35, 0.66, 0.5, tall: 0.25)
    }

    private func drawRain(_ pen: Pen) {
        pen.fade([0x0A0B2C, 0x1B1550, 0x3A1B63], from: 0, to: Self.floor)
        let random = dice(21)
        for index in 0..<13 {
            let x = CGFloat(index) / 13, width = 0.05 + random() * 0.05, height = 0.16 + random() * 0.3
            pen.box(x, Self.floor - height, width, height, 0x0B0A2A, 0.92)
            for _ in 0..<Int((height * 70).rounded(.up)) where random() > 0.35 {
                let column = (random() * 4).rounded(.down), row = (random() * height * 40).rounded(.down)
                pen.box(x + 0.008 + column * (width - 0.012) / 4, Self.floor - height + 0.012 + row / 40 * 0.95, 0.008, 0.011,
                        random() > 0.5 ? 0xFFC46B : 0x7FD8FF, 0.75)
            }
        }
        let colors: [UInt32] = [0xFF4FA0, 0xFF9A4A, 0x38D6FF, 0x7A5CFF, 0xFFD36B]
        var lamps: [(x: CGFloat, color: UInt32, size: CGFloat)] = []
        for _ in 0..<17 {
            let x = random(), y = 0.3 + random() * 0.32, size = 0.018 + random() * 0.036, color = colors[Int(random() * 5)]
            pen.dot(x, y, size, color, 0.3)
            pen.dot(x, y, size * 0.8, color, 0.22)
            lamps.append((x, color, size))
        }
        // The wet street mirrors the lamps as long stripes.
        pen.fade([0x1A1242, 0x0B0826], from: Self.floor, to: 1)
        pen.context.saveGState()
        pen.context.clip(to: CGRect(x: 0, y: Self.floor * pen.side, width: pen.side, height: pen.side))
        for lamp in lamps { pen.light(lamp.color, 0.6, lamp.x, 0.8, lamp.size * 1.5, tall: 5.5) }
        pen.context.restoreGState()
        for _ in 0..<70 {
            let x = random() * 1.1, y = random(), length = 0.03 + random() * 0.04
            pen.line(x, y, to: x - length * 0.18, y + length, 0xCFE4FF, 0.1 + random() * 0.16, width: 0.0018)
        }
    }

    private func drawGrid(_ pen: Pen) {
        pen.fade([0x0E0636, 0x3A0F7A, 0xB8228F], from: 0, to: Self.floor)
        pen.stars(34, to: 0.3, dice(3))
        pen.light(0xFF4FA0, 0.8, 0.5, 0.42, 0.5)
        pen.context.saveGState()
        pen.context.addEllipse(in: CGRect(x: 0.25 * pen.side, y: 0.15 * pen.side, width: 0.5 * pen.side, height: 0.5 * pen.side))
        pen.context.clip()
        pen.fade([0xFFE27A, 0xFF8A4A, 0xFF3F96], from: 0.15, to: 0.65)
        for index in 0..<6 {
            let step = CGFloat(index)
            pen.box(0.2, 0.42 + step * 0.038, 0.6, 0.006 + step * 0.0032, 0x7A1A88)
        }
        pen.context.restoreGState()
        pen.fade([0x2A0A5E, 0x0B0528], from: Self.floor, to: 1)
        for index in -14...14 {
            let step = CGFloat(index)
            pen.line(0.5 + step * 0.045, Self.floor, to: 0.5 + step * 0.24, 1, 0xFF4FD0, 0.6, width: 0.003)
        }
        for index in 0..<9 {
            let y = Self.floor + 0.36 * pow(CGFloat(index) / 8, 2)
            pen.line(0, y, to: 1, y, 0x38D6FF, 0.55, width: 0.003)
        }
    }

    private func drawDusk(_ pen: Pen) {
        pen.fade([0x2A1470, 0x9C2E8C, 0xFF6A4A, 0xFFC26B], from: 0, to: Self.floor)
        pen.light(0xFFE9A8, 0.95, 0.72, 0.43, 0.34)
        pen.dot(0.72, 0.43, 0.085, 0xFFF3CF)
        pen.shape([(0, 0.64), (0, 0.5), (0.1, 0.5), (0.13, 0.43), (0.27, 0.43), (0.3, 0.5), (0.44, 0.53), (0.52, 0.6), (1, 0.6), (1, 0.64)], 0x7A2468)
        pen.shape([(0, 0.64), (0, 0.585), (0.2, 0.56), (0.42, 0.6), (0.66, 0.565), (0.84, 0.6), (1, 0.57), (1, 0.64)], 0x4A1650)
        pen.fade([0x5E1D4E, 0x1E0C32], from: Self.floor, to: 1)
        pen.light(0xFFB05A, 0.5, 0.72, 0.66, 0.45, tall: 0.22)
    }

    private func drawCoast(_ pen: Pen) {
        pen.fade([0x040B2C, 0x0C2C6E, 0x2C6FB8], from: 0, to: 0.5)
        let random = dice(11)
        pen.stars(50, to: 0.4, random)
        pen.light(0xBFE4FF, 0.7, 0.27, 0.21, 0.4)
        pen.dot(0.27, 0.21, 0.075, 0xF4FAFF)
        pen.dot(0.25, 0.195, 0.014, 0xC9DDF2, 0.8)
        pen.dot(0.295, 0.23, 0.019, 0xC9DDF2, 0.8)
        pen.dot(0.28, 0.175, 0.009, 0xC9DDF2, 0.8)
        pen.fade([0x1D5AA6, 0x0A2458], from: 0.5, to: Self.floor)
        for index in 0..<34 {
            let step = CGFloat(index), y = 0.503 + step * 0.004, width = 0.012 + random() * 0.05 + step * 0.0016
            let x = 0.27 + (random() - 0.5) * (0.05 + step * 0.006)
            pen.line(x - width / 2, y, to: x + width / 2, y, 0xE6F5FF, 0.75 - step * 0.012, width: 0.0026)
        }
        pen.shape([(0.62, 0.5), (0.7, 0.45), (0.8, 0.462), (0.9, 0.41), (1, 0.43), (1, 0.52), (0.62, 0.52)], 0x061738)
        pen.box(0.905, 0.345, 0.014, 0.075, 0x0B1C40)
        pen.light(0xFFE28A, 0.95, 0.912, 0.345, 0.13)
        pen.dot(0.912, 0.345, 0.012, 0xFFF6D0)
        pen.fade([0x0C1C44, 0x050A20], from: Self.floor, to: 1)
        pen.light(0x8CC8FF, 0.35, 0.3, 0.68, 0.5, tall: 0.25)
    }

    private func drawTunnel(_ pen: Pen) {
        pen.fill(0x070A20)
        pen.light(0x38D6FF, 0.9, 0.5, 0.5, 0.42)
        for index in 0..<8 {
            let part = pow(CGFloat(index) / 7, 1.9), half = 0.1 + part * 0.62, top = 0.47 - part * 0.62, bottom = Self.floor + part * 0.42
            let isPink = index % 2 == 1
            pen.context.saveGState()
            pen.context.move(to: pen.point(0.5 - half, bottom))
            pen.context.addLine(to: pen.point(0.5 - half, top + half * 0.75))
            pen.context.addCurve(to: pen.point(0.5 + half, top + half * 0.75), control1: pen.point(0.5 - half, top), control2: pen.point(0.5 + half, top))
            pen.context.addLine(to: pen.point(0.5 + half, bottom))
            pen.context.setShadow(offset: .zero, blur: 0.04 * pen.side, color: pen.color(isPink ? 0xFF4FA0 : 0x38D6FF))
            pen.context.setStrokeColor(pen.color(isPink ? 0xFF8CC4 : 0xA8EEFF, 0.35 + part * 0.65))
            pen.context.setLineWidth((0.004 + part * 0.016) * pen.side)
            pen.context.strokePath()
            pen.context.restoreGState()
        }
        pen.fade([0x15365E, 0x080A22], from: Self.floor, to: 1)
        pen.light(0x38D6FF, 0.5, 0.5, 0.66, 0.4, tall: 0.3)
        pen.light(0xFF4FA0, 0.35, 0.12, 0.85, 0.3, tall: 0.6)
        pen.light(0xFF4FA0, 0.35, 0.88, 0.85, 0.3, tall: 0.6)
    }
}
