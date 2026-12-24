import SwiftUI

/// The pictures inside the widgets. The app shows the same views, so a preview is always what the widget will show.
/// Every face paints its own background, because the car screen removes the one the system draws.

struct PhotoFace: View {
    let image: UIImage?
    var body: some View {
        GeometryReader { box in
            if let image {
                Image(uiImage: image).resizable().scaledToFill()
                    .frame(width: box.size.width, height: box.size.height).clipped()
            } else {
                Face { side in
                    VStack(spacing: side * 0.06) {
                        Image(systemName: "plus").font(.system(size: side * 0.2, weight: .semibold))
                        Text("Add your car").font(.soraFixed(side * 0.1))
                    }
                }
            }
        }
        .accessibilityElement().accessibilityLabel(image == nil ? "Add your car" : "Photo of your car")
    }
}

/// A square drawing area with the dark widget background.
struct Face<Content: View>: View {
    var background = AnyShapeStyle(Color.widgetBack)
    @ViewBuilder let content: (CGFloat) -> Content
    var body: some View {
        GeometryReader { box in
            content(min(box.size.width, box.size.height))
                .frame(width: box.size.width, height: box.size.height)
                .background(background)
                .foregroundStyle(Color.ink)
        }
    }
}

struct GlowRing: View {
    let progress: Double
    let glow: Glow
    let side: CGFloat
    var body: some View {
        ZStack {
            Circle().stroke(Color(hex: 0x2C2766), lineWidth: side * 0.065)
            Circle().trim(from: 0, to: max(0.005, min(1, progress)))
                .stroke(glow.gradient, style: StrokeStyle(lineWidth: side * 0.065, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .padding(side * 0.1)
    }
}

struct ClockFace: View {
    let date: Date
    let style: ClockStyle
    let glow: Glow

    private var time: String {
        // The hour and minutes in the person's own 12 or 24 hour style, without AM or PM.
        var format = Date.FormatStyle.dateTime.hour(.defaultDigits(amPM: .omitted)).minute(.twoDigits)
        format.locale = .autoupdatingCurrent
        return date.formatted(format)
    }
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
                let parts = time.split { !$0.isNumber }.map(String.init)
                VStack(spacing: -side * 0.06) {
                    Text(parts.first ?? "")
                    Text(parts.last ?? "").foregroundStyle(glow.gradient)
                }
                .font(.soraFixed(side * 0.44, .bold)).lineLimit(1)
            case .bar:
                VStack(alignment: .leading, spacing: side * 0.1) {
                    Text(day).font(.soraFixed(side * 0.11)).foregroundStyle(Color.soft)
                    Text(time).font(.soraFixed(side * 0.29)).minimumScaleFactor(0.6).lineLimit(1)
                    GeometryReader { bar in
                        Capsule().fill(Color(hex: 0x2C2766))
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
            }
        }
        .accessibilityElement().accessibilityLabel("Clock, \(time)")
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
                    Text(title).font(.soraFixed(side * 0.085))
                }
                .lineLimit(1).minimumScaleFactor(0.55).padding(.horizontal, side * 0.21)
            }
        }
        .accessibilityElement().accessibilityLabel([text.big, text.small, title].joined(separator: " "))
    }
}

struct NameFace: View {
    let name: String
    let glow: Glow
    var body: some View {
        Face(background: AnyShapeStyle(LinearGradient(colors: [Color(hex: 0x6A2CF5), Color(hex: glow.deep)],
                                                     startPoint: .topLeading, endPoint: .bottomTrailing))) { side in
            Text(name).font(.soraFixed(side * 0.3, .bold)).lineSpacing(-side * 0.04)
                .lineLimit(2).minimumScaleFactor(0.35)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(side * 0.1)
        }
        .accessibilityElement().accessibilityLabel("My car, \(name)")
    }
}

/// Shown when a widget on the screen needs something from the person first.
struct PromptFace: View {
    let icon: String
    let title: String
    let detail: String

    static func locked(_ kind: WidgetKindID) -> PromptFace {
        PromptFace(icon: "lock.fill", title: kind.title, detail: "Open the app\nto get Plus")
    }
    static func unset(_ kind: WidgetKindID) -> PromptFace {
        PromptFace(icon: "pencil", title: kind.title, detail: "Open the app\nto set it up")
    }

    var body: some View {
        Face { side in
            VStack(spacing: side * 0.05) {
                Image(systemName: icon).font(.system(size: side * 0.16, weight: .semibold)).foregroundStyle(Glow.pink.gradient)
                Text(title).font(.soraFixed(side * 0.12))
                Text(detail).font(.soraFixed(side * 0.085, .regular)).foregroundStyle(Color.soft)
                    .multilineTextAlignment(.center)
            }
        }
        .accessibilityElement().accessibilityLabel("\(title). \(detail)")
    }
}
