// Not part of the app. See README.md in this folder.
// Backdrop.tunnel "Light tunnel", rim 0x7FE6FF. ClockStyle.horizon "Horizon".

extension Backdrop {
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

/* In ClockFace:
            case .horizon:
                Horizon(progress: dayProgress(date), time: time, glow: glow, side: side)
*/

/// The day as a path: it crosses the line at 6 and 18, and is highest at noon.
private struct Horizon: View {
    let progress: Double
    let time: String
    let glow: Glow
    let side: CGFloat

    private struct Wave: Shape {
        func path(in box: CGRect) -> Path {
            Path { path in
                for step in 0...60 {
                    let point = Horizon.point(Double(step) / 60, in: box)
                    if step == 0 { path.move(to: point) } else { path.addLine(to: point) }
                }
            }
        }
    }
    private static func point(_ part: Double, in box: CGRect) -> CGPoint {
        CGPoint(x: box.minX + box.width * part, y: box.midY - sin(.pi * 2 * (part - 0.25)) * box.height / 2)
    }

    var body: some View {
        let line = StrokeStyle(lineWidth: side * 0.022, lineCap: .round, lineJoin: .round)
        VStack(alignment: .leading, spacing: side * 0.1) {
            Text(time).font(.soraFixed(side * 0.2)).lineLimit(1).minimumScaleFactor(0.6)
            GeometryReader { box in
                let now = Horizon.point(progress, in: CGRect(origin: .zero, size: box.size))
                Capsule().fill(Color.soft.opacity(0.35)).frame(height: side * 0.008).position(x: box.size.width / 2, y: box.size.height / 2)
                Track(shape: Wave().stroke(style: line))
                Wave().stroke(glow.gradient, style: line)
                    .mask(alignment: .leading) { Rectangle().frame(width: max(0, now.x) + side * 0.02).padding(.vertical, -side * 0.05) .offset(x: -side * 0.02) }
                Circle().fill(Color.ink).frame(width: side * 0.11).position(now)
            }
            .frame(height: side * 0.4)
        }
        .padding(.horizontal, side * 0.1).padding(.vertical, side * 0.08)
    }
}

