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
    func rim(_ glow: Glow, _ part: DayPart) -> UInt32 {
        switch self {
        case .night: glow.hex
        case .sky: Sky(part).rim
        case .aurora: 0x2BF0A0
        case .rain: 0xFF9A4A
        case .grid: 0xFF4FD0
        default: 0xFFFFFF  // photos bring their own light
        }
    }

    /// How dark the car gets, so it sits in the scene.
    func shade(_ part: DayPart) -> (color: UInt32, strength: CGFloat) {
        switch self {
        case .sky: Sky(part).shade
        // The light of each place, measured in its photo.
        case .track: (0x0D1A26, 0.10)
        case .desert: (0x231D17, 0.13)
        case .garage: (0x0B1015, 0.11)
        case .showroom: (0x0C0C14, 0.10)
        case .coast: (0x1A334D, 0.03)
        case .skyline: (0x190C2C, 0.34)
        case .canyon: (0x181823, 0.15)
        case .sunset: (0x27170F, 0.21)
        case .snow: (0x193144, 0.09)
        case .rooftop: (0x1C1133, 0.28)
        case .lastlap: (0x251414, 0.24)
        case .autumn: (0x201910, 0.08)
        case .golden: (0x1F1710, 0.14)
        case .hangar: (0x17120F, 0.24)
        case .workshop: (0x0D1719, 0.10)
        default: (0x120A3C, 0.16)
        }
    }

    func softShadow(under car: CGRect, in context: CGContext, side: CGFloat) {
        Pen(context: context, side: side).light(0x05061A, 0.95, car.midX / side, (car.maxY - car.height * 0.03) / side, car.width * 0.56 / side, tall: 0.16)
    }

    /// A shadow with soft edges, made of thin layers.
    func softShadow(on box: CGRect, strength: CGFloat, blur: CGFloat, in context: CGContext) {
        let layers = 16, alpha = 1 - pow(1 - strength, 1 / CGFloat(layers))
        context.setFillColor(UIColor(white: 0, alpha: alpha).cgColor)
        for layer in 0..<layers {
            let move = blur * 2 * (1 - 2 * (CGFloat(layer) + 0.5) / CGFloat(layers))
            context.fillEllipse(in: box.insetBy(dx: -move, dy: -max(move, -box.height * 0.45)))
        }
    }

    /// The photo of a place. Small tiles use a small copy, so twenty of them open quickly.
    private func drawPhoto(_ view: CarView, side: CGFloat) {
        let name = "bg-\(rawValue)" + (hasTwoViews && view == .front ? "-front" : "") + (side <= 120 ? "-small" : "")
        UIImage(named: name)?.draw(in: CGRect(x: 0, y: 0, width: side, height: side))
    }

    func draw(glow: Glow, part: DayPart, view: CarView = .side, in context: CGContext, side: CGFloat) {
        let pen = Pen(context: context, side: side)
        context.saveGState()
        context.clip(to: CGRect(x: 0, y: 0, width: side, height: side))
        switch self {
        case .night: drawNight(pen, glow)
        case .sky: drawSky(pen, part)
        case .aurora: drawAurora(pen)
        case .rain: drawRain(pen)
        case .grid: drawGrid(pen)
        default: drawPhoto(view, side: side)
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

    private func drawSky(_ pen: Pen, _ part: DayPart) {
        let sky = Sky(part)
        pen.fade(sky.colors, from: 0, to: Self.floor)
        if sky.stars > 0 { pen.stars(sky.stars, to: part == .night ? 0.5 : 0.28, dice(11)) }
        if let sun = sky.sun {
            pen.light(sun.halo, 0.95, sun.x, sun.y, 0.42)
            pen.dot(sun.x, sun.y, sun.size, sun.color)
        }
        if part == .night {
            pen.light(0xBFD4FF, 0.5, 0.77, 0.18, 0.24)
            pen.dot(0.77, 0.18, 0.055, 0xF4F7FF)
            for crater: (CGFloat, CGFloat, CGFloat) in [(0.755, 0.165, 0.012), (0.785, 0.195, 0.016), (0.79, 0.16, 0.008)] {
                pen.dot(crater.0, crater.1, crater.2, 0xCBD6F2)
            }
        }
        let clouds: [(x: CGFloat, y: CGFloat, width: CGFloat)] = [(0.22, 0.2, 0.2), (0.6, 0.3, 0.26), (0.95, 0.24, 0.18), (0.08, 0.38, 0.16)]
        let puffs: [(x: CGFloat, y: CGFloat, size: CGFloat)] = [(-0.3, 0.02, 0.5), (0, 0, 0.8), (0.34, 0.03, 0.55)]
        for cloud in clouds {
            for puff in puffs {
                pen.light(sky.cloud, part == .day ? 0.75 : 0.4, cloud.x + puff.x * cloud.width, cloud.y + puff.y, puff.size * cloud.width, tall: 0.22)
            }
        }
        pen.shape([(0, 0.64), (0, 0.53), (0.1, 0.5), (0.21, 0.545), (0.33, 0.47), (0.45, 0.54), (0.58, 0.5),
                   (0.7, 0.55), (0.83, 0.485), (0.93, 0.53), (1, 0.51), (1, 0.64)], sky.far)
        pen.shape([(0, 0.64), (0, 0.595), (0.14, 0.575), (0.3, 0.605), (0.46, 0.585), (0.62, 0.61), (0.8, 0.575), (1, 0.6), (1, 0.64)], sky.near)
        pen.fade(sky.road, from: Self.floor, to: 1)
        if let sun = sky.sun {
            // The road takes some of the sun's color.
            pen.context.saveGState()
            pen.context.clip(to: CGRect(x: 0, y: Self.floor * pen.side, width: pen.side, height: pen.side))
            pen.light(sun.halo, part == .day ? 0.12 : 0.5, sun.x, 0.7, 0.5, tall: 0.3)
            pen.context.restoreGState()
        }
        for index in 0..<5 { pen.box(0.02 + CGFloat(index) * 0.22, 0.93, 0.12, 0.008, 0xFFFFFF, part == .day ? 0.75 : 0.4) }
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
}

/// The colors of the sky and the road at a time of day.
private struct Sky {
    var colors: [UInt32]
    var sun: (x: CGFloat, y: CGFloat, size: CGFloat, color: UInt32, halo: UInt32)?
    var stars = 0
    var cloud: UInt32
    var far: UInt32
    var near: UInt32
    var road: [UInt32]
    var rim: UInt32
    var shade: (color: UInt32, strength: CGFloat)

    init(_ part: DayPart) {
        switch part {
        case .dawn:
            self.init([0x3B3F8F, 0xB07CC6, 0xFFB08A, 0xFFE0A6], sun: (0.2, 0.56, 0.05, 0xFFF1C9, 0xFFB46B), cloud: 0xFFD3D9,
                      far: 0x8D6CB0, near: 0x4F4385, road: [0x6A5A94, 0x2C274F], rim: 0xFFC58A, shade: (0x3A2A6A, 0.14))
        case .day:
            self.init([0x1E7BE0, 0x55ADF5, 0xBFE6FF], sun: (0.8, 0.17, 0.055, 0xFFFFFF, 0xFFF3B8), cloud: 0xFFFFFF,
                      far: 0x6FA9D8, near: 0x3E9A74, road: [0x77859A, 0x4A5568], rim: 0xFFFFFF, shade: (0x103060, 0.03))
        case .sunset:
            self.init([0x3A2A8C, 0xC23C86, 0xFF7A3C, 0xFFD25E], sun: (0.7, 0.55, 0.085, 0xFFF0A8, 0xFF8A3C), cloud: 0xFF9E7A,
                      far: 0x8A2F72, near: 0x4A1D5C, road: [0x7A3A5E, 0x2A1638], rim: 0xFFB04A, shade: (0x5A1A3C, 0.16))
        case .dusk:
            self.init([0x0B1550, 0x2F3FA0, 0x8A5CC8, 0xF08AA8], stars: 16, cloud: 0x7A6AC8,
                      far: 0x3A3A86, near: 0x1C1F56, road: [0x34346E, 0x12122F], rim: 0xC79BFF, shade: (0x120A3C, 0.24))
        case .night:
            self.init([0x030720, 0x0B1A4C, 0x24408A], stars: 60, cloud: 0x2A4488,
                      far: 0x14275F, near: 0x0A1538, road: [0x1A2752, 0x070B1E], rim: 0x9FC4FF, shade: (0x050A28, 0.34))
        }
    }

    private init(_ colors: [UInt32], sun: (x: CGFloat, y: CGFloat, size: CGFloat, color: UInt32, halo: UInt32)? = nil, stars: Int = 0,
                 cloud: UInt32, far: UInt32, near: UInt32, road: [UInt32], rim: UInt32, shade: (color: UInt32, strength: CGFloat)) {
        (self.colors, self.sun, self.stars, self.cloud) = (colors, sun, stars, cloud)
        (self.far, self.near, self.road, self.rim, self.shade) = (far, near, road, rim, shade)
    }
}
