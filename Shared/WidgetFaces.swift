import SwiftUI
import WidgetKit

/// The pictures inside the widgets. The app shows the same views, so a preview is always what the widget will show.
/// Every face paints its own background, because the car screen removes the one the system draws.
/// The Clear and Tinted looks of the Home Screen are the exception: there everything painted turns white, so the background stays out.

struct PhotoFace: View {
    let image: UIImage?
    var words: PhotoWords?
    var name = ""
    var date = Date.now

    private var time: String {
        let parts = clockParts(date, uses24Hours: uses24Hours())
        return "\(parts.hour):\(parts.minute)"
    }
    private var day: String { date.formatted(.dateTime.weekday(.wide).month(.wide).day()) }
    private var shownName: String { words?.name == true ? name : "" }
    private var spoken: String {
        guard image != nil else { return String(localized: "Add your car") }
        return [String(localized: "Photo of your car"), shownName, words?.time == true ? time : "", words?.date == true ? day : ""].filter { !$0.isEmpty }.joined(separator: ", ")
    }

    var body: some View {
        GeometryReader { box in
            let side = min(box.size.width, box.size.height)
            if let image {
                CarPicture(image: image, box: box.size)
                    .overlay { if let words, words.time || words.date || !shownName.isEmpty { overlay(words, side) } }
            } else {
                Face { side in
                    VStack(spacing: side * 0.06) {
                        Image(systemName: "plus").font(.system(size: side * 0.2, weight: .semibold))
                        if side > 100 { Text("Add your car").font(.soraFixed(side * 0.1)) }
                    }
                }
            }
        }
        .accessibilityElement().accessibilityLabel(spoken)
    }

    private func overlay(_ words: PhotoWords, _ side: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            if words.time { Text(time).font(.soraFixed(side * 0.19)).tight(-side * 0.006) }
            if words.date { Text(day).font(.soraFixed(side * (words.time ? 0.068 : 0.085))).padding(.top, words.time ? 0 : side * 0.015) }
            Spacer(minLength: 0)
            if !shownName.isEmpty { Text(shownName).font(.soraFixed(side * 0.09)) }
        }
        .lineLimit(1).minimumScaleFactor(0.5)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .padding(.horizontal, side * 0.09).padding(.vertical, side * 0.07)
        .foregroundStyle(.white)
        .background { Shade(top: words.time || words.date, bottom: !shownName.isEmpty) }
    }
}

private struct CarPicture: View {
    let image: UIImage
    let box: CGSize
    var body: some View {
        Image(uiImage: image).resizable().widgetAccentedRenderingMode(.fullColor).scaledToFill()
            .frame(width: box.width, height: box.height).clipped()
    }
}

/// Darkens the photo behind the words, so they can be read on a bright sky too.
private struct Shade: View {
    var top = true
    var bottom = false
    @Environment(\.widgetRenderingMode) private var mode
    var body: some View {
        if mode != .accented {
            LinearGradient(stops: [.init(color: .black.opacity(top ? 0.62 : 0), location: 0), .init(color: .black.opacity(top ? 0.4 : 0), location: 0.26), .init(color: .clear, location: 0.5),
                                   .init(color: .clear, location: 0.72), .init(color: .black.opacity(bottom ? 0.6 : 0), location: 1)], startPoint: .top, endPoint: .bottom)
        }
    }
}

/// The car in the weather outside: how warm it is, what changes next, and rain or snow that falls when it really does.
struct WeatherFace: View {
    let image: UIImage?
    let forecast: Forecast
    let date: Date
    @Environment(\.widgetRenderingMode) private var mode

    private var now: Forecast.Hour? { forecast.hour(at: date) }
    private var degrees: String? {
        now.map { Measurement(value: $0.celsius, unit: UnitTemperature.celsius)
            .formatted(.measurement(width: .narrow, usage: .weather, hidesScaleName: true, numberFormatStyle: .number.precision(.fractionLength(0)))) }
    }
    private var words: String { forecast.words(at: date) ?? String(localized: "No weather right now") }

    var body: some View {
        GeometryReader { box in
            let side = min(box.size.width, box.size.height)
            ZStack {
                if let image {
                    CarPicture(image: image, box: box.size)
                } else if mode != .accented {
                    LinearGradient(colors: [Color(hex: 0x1D3A6E), Color(hex: 0x0F1B38)], startPoint: .top, endPoint: .bottom)
                }
                if let sky = now?.sky, mode != .accented { Falling(sky: sky) }
                VStack(alignment: .leading, spacing: 0) {
                    if let degrees { Text(degrees).font(.soraFixed(side * 0.21)).tight(-side * 0.006) }
                    Text(words).font(.soraFixed(side * 0.085))
                    Spacer(minLength: 0)
                    // Apple asks for its name next to its weather.
                    Text(verbatim: "\u{F8FF} Weather").font(.system(size: side * 0.062, weight: .semibold)).environment(\.layoutDirection, .leftToRight)
                }
                .lineLimit(1).minimumScaleFactor(0.5)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                .padding(.horizontal, side * 0.09).padding(.vertical, side * 0.07)
                .foregroundStyle(.white)
                .background { Shade(bottom: true) }
            }
            .frame(width: box.size.width, height: box.size.height)
        }
        .accessibilityElement().accessibilityLabel([String(localized: "Weather"), degrees, words].compactMap(\.self).joined(separator: ", "))
    }
}

/// Rain, snow or fog in front of the car.
private struct Falling: View {
    let sky: Forecast.Sky
    var body: some View {
        Canvas { context, size in
            var seed: UInt64 = 21
            // The same drops every time, so the picture stands still between two updates.
            func random() -> CGFloat {
                seed = (seed * 1_103_515_245 + 12345) & 0x7FFF_FFFF
                return CGFloat(seed >> 8) / 8_388_608
            }
            let side = min(size.width, size.height)
            switch sky {
            case .rain, .storm:
                context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(hex: 0x0E1A30).opacity(sky == .storm ? 0.4 : 0.26)))
                for _ in 0..<(sky == .storm ? 120 : 85) {
                    let x = random() * 1.15 * size.width, y = (random() * 1.1 - 0.1) * size.height, near = random()
                    let length = side * (0.04 + near * 0.07)
                    var drop = Path()
                    drop.move(to: CGPoint(x: x, y: y))
                    drop.addLine(to: CGPoint(x: x - length * 0.22, y: y + length))
                    context.stroke(drop, with: .color(.white.opacity(0.2 + near * 0.35)), style: StrokeStyle(lineWidth: side * (0.003 + near * 0.004), lineCap: .round))
                }
            case .snow:
                context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(hex: 0x8FA6C8).opacity(0.16)))
                for _ in 0..<95 {
                    let near = random(), radius = side * (0.004 + near * near * 0.014)
                    let place = CGRect(x: random() * size.width - radius, y: random() * size.height - radius, width: radius * 2, height: radius * 2)
                    context.fill(Path(ellipseIn: place), with: .color(.white.opacity(0.45 + near * 0.45)))
                }
            case .fog:
                context.fill(Path(CGRect(origin: .zero, size: size)), with: .linearGradient(Gradient(colors: [Color(hex: 0x8E9BAE).opacity(0.35), Color(hex: 0xC9D2DE).opacity(0.55), Color(hex: 0x8E9BAE).opacity(0.2)]),
                                                                                         startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height)))
            case .clear, .clouds: break
            }
        }
    }
}

/// A square drawing area with the dark widget background.
struct Face<Content: View>: View {
    var background = AnyShapeStyle(Color.widgetBack)
    @ViewBuilder let content: (CGFloat) -> Content
    @Environment(\.widgetRenderingMode) private var mode
    var body: some View {
        GeometryReader { box in
            content(min(box.size.width, box.size.height))
                .frame(width: box.size.width, height: box.size.height)
                .background { if mode != .accented { Rectangle().fill(background) } }
                .foregroundStyle(Color.ink)
        }
    }
}

/// The part of a ring or bar that is not filled yet.
struct Track<Outline: Shape>: View {
    let shape: Outline
    var width: CGFloat?
    @Environment(\.widgetRenderingMode) private var mode
    var body: some View {
        let color = mode == .accented ? Color.white.opacity(0.25) : Color(hex: 0x2C2766)
        if let width { shape.stroke(color, lineWidth: width) } else { shape.fill(color) }
    }
}

struct GlowRing: View {
    let progress: Double
    let glow: Glow
    let side: CGFloat
    var body: some View {
        ZStack {
            Track(shape: Circle(), width: side * 0.065)
            Circle().trim(from: 0, to: max(0.005, min(1, progress)))
                .stroke(glow.gradient, style: StrokeStyle(lineWidth: side * 0.065, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .padding(side * 0.1)
        .environment(\.layoutDirection, .leftToRight)  // rings fill clockwise in every language
    }
}

struct ClockFace: View {
    let date: Date
    let style: ClockStyle
    let glow: Glow
    @Environment(\.layoutDirection) private var direction

    private var parts: (hour: String, minute: String) { clockParts(date, uses24Hours: uses24Hours()) }
    private var time: String { "\(parts.hour):\(parts.minute)" }
    private var day: String { date.formatted(.dateTime.weekday(.abbreviated).day()) }

    var body: some View {
        Face { side in
            switch style {
            case .ring:
                ZStack {
                    GlowRing(progress: dayProgress(date), glow: glow, side: side)
                    Text(time).font(.soraFixed(side * 0.205)).minimumScaleFactor(0.6).lineLimit(1).padding(side * 0.17)
                }
            case .dial:
                Dial(date: date, glow: glow, side: side)
            case .digits:
                VStack(spacing: -side * 0.06) {
                    Text(parts.hour)
                    Text(parts.minute).foregroundStyle(glow.gradient)
                }
                .font(.soraFixed(side * 0.44, .bold)).lineLimit(1)
            case .bar:
                VStack(alignment: .leading, spacing: side * 0.1) {
                    Text(day).font(.soraFixed(side * 0.11)).foregroundStyle(Color.soft)
                    Text(time).font(.soraFixed(side * 0.29)).minimumScaleFactor(0.6).lineLimit(1)
                    GeometryReader { bar in
                        Track(shape: Capsule())
                        Capsule().fill(glow.gradient)
                            .frame(width: max(bar.size.height, bar.size.width * dayProgress(date)))
                    }
                    .frame(height: side * 0.075)
                }
                .padding(side * 0.11)
            case .date:
                VStack(spacing: side * 0.01) {
                    Text(date.formatted(.dateTime.weekday(.wide))).font(.soraFixed(side * 0.11)).foregroundStyle(glow.color)
                    Text(date.formatted(.dateTime.day())).font(.soraFixed(side * 0.42, .bold))
                    Text(time).font(.soraFixed(side * 0.15))
                }
                .lineLimit(1).minimumScaleFactor(0.6).padding(side * 0.08)
            case .gauge:
                DayGauge(progress: dayProgress(date), time: time, day: day, glow: glow, side: side)
            case .flip:
                HStack(spacing: side * 0.04) {
                    FlipCard(text: parts.hour, fill: AnyShapeStyle(Color.ink), side: side)
                    FlipCard(text: parts.minute, fill: AnyShapeStyle(glow.gradient), side: side)
                }
            case .orbit:
                Orbit(date: date, time: time, glow: glow, side: side)
            }
        }
        // Clocks are not mirrored in languages that read from the right. Only the bar with its words is.
        .environment(\.layoutDirection, style == .bar ? direction : .leftToRight)
        .accessibilityElement().accessibilityLabel("Clock, \(time)")
    }
}

private struct DayGauge: View {
    let progress: Double
    let time: String
    let day: String
    let glow: Glow
    let side: CGFloat
    var body: some View {
        let line = StrokeStyle(lineWidth: side * 0.07, lineCap: .round)
        ZStack {
            Track(shape: Circle().trim(from: 0, to: 2.0 / 3).rotation(.degrees(150)).stroke(style: line)).padding(side * 0.14)
            Circle().trim(from: 0, to: max(0.005, progress) * 2 / 3).rotation(.degrees(150)).stroke(glow.gradient, style: line).padding(side * 0.14)
            ForEach(0..<9, id: \.self) { mark in
                Capsule().fill(Color.soft.opacity(0.7)).frame(width: side * 0.012, height: side * 0.03)
                    .offset(y: -side * 0.28).rotationEffect(.degrees(Double(mark) * 30 - 120))
            }
            Text(time).font(.soraFixed(side * 0.19)).lineLimit(1).minimumScaleFactor(0.6).padding(.horizontal, side * 0.24)
            Text(day).font(.soraFixed(side * 0.09)).foregroundStyle(Color.soft).offset(y: side * 0.25)
        }
        .offset(y: side * 0.04)
    }
}

/// A card split in two, like the boards at a train station.
private struct FlipCard: View {
    let text: String
    let fill: AnyShapeStyle
    let side: CGFloat
    var body: some View {
        let corner = side * 0.08, half = side * 0.294, gap = side * 0.012
        let halves = VStack(spacing: gap) {
            UnevenRoundedRectangle(topLeadingRadius: corner, topTrailingRadius: corner).frame(height: half)
            UnevenRoundedRectangle(bottomLeadingRadius: corner, bottomTrailingRadius: corner).frame(height: half)
        }
        ZStack {
            VStack(spacing: gap) {
                Track(shape: UnevenRoundedRectangle(topLeadingRadius: corner, topTrailingRadius: corner)).frame(height: half)
                Track(shape: UnevenRoundedRectangle(bottomLeadingRadius: corner, bottomTrailingRadius: corner)).frame(height: half).opacity(0.7)
            }
            Text(text).font(.soraFixed(side * 0.27, .bold)).foregroundStyle(fill).lineLimit(1).minimumScaleFactor(0.6).mask { halves }
        }
        .frame(width: side * 0.41)
    }
}

/// The minute goes round on the outer ring, the hour on the inner one.
private struct Orbit: View {
    let date: Date
    let time: String
    let glow: Glow
    let side: CGFloat
    var body: some View {
        let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
        let minute = Double(parts.minute ?? 0) / 60, hour = (Double((parts.hour ?? 0) % 12) + minute) / 12
        ZStack {
            Track(shape: Circle(), width: side * 0.012).frame(width: side * 0.76)
            Track(shape: Circle(), width: side * 0.012).frame(width: side * 0.54)
            Circle().trim(from: 0, to: max(0.002, minute)).stroke(glow.gradient, style: StrokeStyle(lineWidth: side * 0.022, lineCap: .round))
                .rotationEffect(.degrees(-90)).frame(width: side * 0.76)
            Circle().fill(glow.color).frame(width: side * 0.1).offset(y: -side * 0.38).rotationEffect(.degrees(minute * 360))
            Circle().fill(Color.ink).frame(width: side * 0.13).offset(y: -side * 0.27).rotationEffect(.degrees(hour * 360))
            Text(time).font(.soraFixed(side * 0.12)).lineLimit(1)
        }
    }
}

private struct Dial: View {
    let date: Date
    let glow: Glow
    let side: CGFloat
    var body: some View {
        let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
        let minute = Double(parts.minute ?? 0)
        let hour = Double((parts.hour ?? 0) % 12) + minute / 60
        ZStack {
            ForEach(0..<12, id: \.self) { mark in
                Capsule().fill(mark % 3 == 0 ? Color.ink : Color.soft.opacity(0.5))
                    .frame(width: side * (mark % 3 == 0 ? 0.03 : 0.015), height: side * 0.08)
                    .offset(y: -side * 0.38).rotationEffect(.degrees(Double(mark) * 30))
            }
            hand(length: 0.22, width: 0.05, angle: hour * 30, fill: AnyShapeStyle(Color.ink))
            hand(length: 0.33, width: 0.036, angle: minute * 6, fill: AnyShapeStyle(glow.gradient))
            Circle().fill(glow.color).frame(width: side * 0.09)
        }
    }
    private func hand(length: CGFloat, width: CGFloat, angle: Double, fill: AnyShapeStyle) -> some View {
        Capsule().fill(fill).frame(width: side * width, height: side * length)
            .offset(y: -side * length / 2).rotationEffect(.degrees(angle))
    }
}

struct CountdownFace: View {
    let title: String
    let text: CountdownText
    let glow: Glow
    var body: some View {
        Face { side in
            ZStack {
                GlowRing(progress: text.progress, glow: glow, side: side)
                VStack(spacing: 0) {
                    Text(text.big).font(.soraFixed(side * (text.big.count > 3 ? 0.17 : 0.25)))
                    if !text.small.isEmpty { Text(text.small).font(.soraFixed(side * 0.08, .regular)).foregroundStyle(Color.soft) }
                    Text(title).font(.soraFixed(side * 0.085)).padding(.horizontal, side * 0.025)
                }
                .lineLimit(1).minimumScaleFactor(0.55).padding(.horizontal, side * 0.21)
            }
        }
        .accessibilityElement().accessibilityLabel([text.big, text.small, title].joined(separator: " "))
    }
}

/// Shown when a widget has nothing to show yet, or is not turned on. Apple allows no upgrade messages in widgets, so it never mentions Plus.
/// Somebody who has filled everything in must not read "set it up" (found on a real iPhone, Dec 30, 2026).
struct PromptFace: View {
    let kind: WidgetKindID
    var isLocked = false

    var body: some View {
        Face { side in
            VStack(spacing: side * 0.05) {
                Image(systemName: isLocked ? "lock" : "pencil").font(.system(size: side * 0.16, weight: .semibold)).foregroundStyle(Glow.pink.gradient)
                Text(kind.title).font(.soraFixed(side * 0.12))
                Text(isLocked ? "Open the app\nto turn it on" : "Open the app\nto set it up").font(.soraFixed(side * 0.085, .regular)).foregroundStyle(Color.soft)
                    .multilineTextAlignment(.center)
            }
        }
        .accessibilityElement().accessibilityLabel(isLocked ? "\(kind.title). Open the app to turn it on." : "\(kind.title). Open the app to set it up.")
    }
}
