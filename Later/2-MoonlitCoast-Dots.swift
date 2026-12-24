// Not part of the app. See README.md in this folder.
// Backdrop.coast "Moonlit coast", rim 0xBFE4FF. ClockStyle.dots "Dots".

extension Backdrop {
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
}

/* In ClockFace:
            case .dots:
                Dots(hour: parts.hour, minute: Int(parts.minute) ?? 0, day: day, glow: glow, side: side)
*/

/// One dot for every minute of the hour.
private struct Dots: View {
    let hour: String
    let minute: Int
    let day: String
    let glow: Glow
    let side: CGFloat
    var body: some View {
        VStack(spacing: side * 0.05) {
            HStack(alignment: .firstTextBaseline) {
                Text(hour).font(.soraFixed(side * 0.24, .bold))
                Spacer(minLength: 0)
                Text(day).font(.soraFixed(side * 0.09)).foregroundStyle(Color.soft)
            }
            .lineLimit(1).minimumScaleFactor(0.6)
            VStack(spacing: side * 0.037) {
                ForEach(0..<6, id: \.self) { row in
                    HStack(spacing: 0) {
                        ForEach(0..<10, id: \.self) { column in
                            Group {
                                if row * 10 + column < minute { Circle().fill(glow.color) } else { Track(shape: Circle()) }
                            }
                            .frame(width: side * 0.054, height: side * 0.054)
                            if column < 9 { Spacer(minLength: 0) }
                        }
                    }
                }
            }
        }
        .padding(.horizontal, side * 0.11).padding(.vertical, side * 0.08)
    }
}

