import AppIntents
import SwiftUI
import WidgetKit

/// The widgets for the road: Drive, Parking, Service and Car facts. They follow the same rules as those in `WidgetFaces.swift`.

/// 45m, 1h 5m, in the words of the person's language.
func spell(minutes: Int, _ width: Duration.UnitsFormatStyle.UnitWidth = .narrow) -> String {
    Duration.seconds(minutes * 60).formatted(.units(allowed: [.hours, .minutes], width: width))
}

private func hour(_ date: Date) -> String { date.formatted(date: .omitted, time: .shortened) }

/// A button in a real widget, a picture of one in the app.
private struct Tap<Action: AppIntent, Label: View>: View {
    let action: Action
    let works: Bool
    @ViewBuilder let label: Label
    var body: some View {
        if works { Button(intent: action) { label }.buttonStyle(.plain) } else { label }
    }
}

/// One tap anywhere on it starts the drive, the next one stops it. A driver should not have to aim.
struct DriveFace: View {
    let live: Live
    let date: Date
    let glow: Glow
    var taps = false

    var body: some View {
        if let driven = live.driven(at: date) {
            let isDue = driven >= Live.untilBreak, minutes = Int(driven / 60)
            let pause = hour(date.addingTimeInterval(Live.untilBreak - driven))
            Tap(action: StopDrive(), works: taps) {
                Face { side in
                    ZStack {
                        GlowRing(progress: driven / Live.untilBreak, glow: glow, side: side)
                        VStack(spacing: side * 0.02) {
                            Text(spell(minutes: minutes)).font(.soraFixed(side * 0.2)).lineLimit(1)
                            (isDue ? Text("Time for a break") : Text("Break at \(pause)"))
                                .font(.soraFixed(side * 0.09, isDue ? .semibold : .regular)).foregroundStyle(isDue ? Color.ink : Color.soft)
                                .lineLimit(2).multilineTextAlignment(.center)
                            Image(systemName: "stop.fill").font(.system(size: side * 0.08)).foregroundStyle(glow.gradient)
                        }
                        .minimumScaleFactor(0.55).padding(.horizontal, side * 0.2)
                    }
                }
                .accessibilityElement()
                .accessibilityLabel("Driving for \(spell(minutes: minutes, .wide)). \(isDue ? String(localized: "Time for a break") : String(localized: "Break at \(pause)"))")
            }
        } else {
            Tap(action: StartDrive(), works: taps) {
                Face { side in
                    VStack(spacing: side * 0.06) {
                        Image(systemName: "steeringwheel").font(.system(size: side * 0.36, weight: .medium)).foregroundStyle(glow.gradient)
                        Text("Start drive").font(.soraFixed(side * 0.12)).lineLimit(1).minimumScaleFactor(0.6)
                    }
                    .padding(.horizontal, side * 0.1)
                }
                .accessibilityElement().accessibilityLabel("Start drive")
            }
        }
    }
}

struct ParkingFace: View {
    let live: Live
    let date: Date
    let glow: Glow
    var taps = false

    private var left: Int? { live.minutesLeft(at: date) }
    private var spoken: String {
        guard live.isParked(at: date) else { return String(localized: "Parking") }
        let time = left.map { $0 == 0 ? String(localized: "Time is up") : String(localized: "\(spell(minutes: $0, .wide)) left") }
        return [live.spot.isEmpty ? String(localized: "Parked") : live.spot, time].compactMap(\.self).joined(separator: ". ")
    }

    var body: some View {
        Face { side in
            VStack(alignment: .leading, spacing: 0) {
                if live.isParked(at: date) { parked(side) } else { empty(side) }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .padding(side * 0.1)
        }
        // In a real widget the buttons on it can be reached one by one.
        .accessibilityElement(children: taps ? .contain : .ignore).accessibilityLabel(spoken)
    }

    private func sign(_ side: CGFloat) -> some View {
        Image(systemName: "parkingsign").font(.system(size: side * 0.13, weight: .bold)).foregroundStyle(glow.gradient)
            .frame(width: side * 0.2, height: side * 0.2).background { Track(shape: RoundedRectangle(cornerRadius: side * 0.05)) }
    }

    @ViewBuilder private func empty(_ side: CGFloat) -> some View {
        HStack(spacing: side * 0.06) {
            sign(side)
            Text("Parking").font(.soraFixed(side * 0.12)).lineLimit(1).minimumScaleFactor(0.6)
        }
        Spacer(minLength: 0)
        HStack(spacing: side * 0.06) {
            ForEach([60, 120], id: \.self) { minutes in
                Tap(action: ParkCar(minutes: minutes), works: taps) {
                    Text(spell(minutes: minutes)).font(.soraFixed(side * 0.17)).lineLimit(1).minimumScaleFactor(0.5).padding(side * 0.03)
                        .frame(maxWidth: .infinity).frame(height: side * 0.4)
                        .background { Track(shape: RoundedRectangle(cornerRadius: side * 0.09)) }
                        .contentShape(.rect)
                        .accessibilityElement().accessibilityLabel(spell(minutes: minutes, .wide))
                }
            }
        }
    }

    @ViewBuilder private func parked(_ side: CGFloat) -> some View {
        HStack(alignment: .top, spacing: side * 0.05) {
            sign(side)
            // Without a meter the spot is what matters, so it stands large below.
            Text(left == nil || live.spot.isEmpty ? String(localized: "Parked") : live.spot).font(.soraFixed(side * 0.1)).lineLimit(2).minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity, minHeight: side * 0.2, alignment: .leading)
            Tap(action: LeaveSpot(), works: taps) {
                Image(systemName: "checkmark").font(.system(size: side * 0.09, weight: .bold))
                    .frame(width: side * 0.2, height: side * 0.2).background { Track(shape: Circle()) }.contentShape(.rect)
                    .accessibilityElement().accessibilityLabel("End parking")
            }
        }
        Spacer(minLength: 0)
        if let left {
            Text(left == 0 ? String(localized: "Time is up") : spell(minutes: left))
                .font(.soraFixed(side * 0.25)).lineLimit(1).minimumScaleFactor(0.5)
            GeometryReader { bar in
                Track(shape: Capsule())
                Capsule().fill(glow.gradient).frame(width: max(bar.size.height, bar.size.width * live.meterLeft(at: date)))
            }
            .frame(height: side * 0.065).padding(.vertical, side * 0.04)
            if let ends = live.meter(at: date) {
                Text("Until \(hour(ends))").font(.soraFixed(side * 0.1, .regular)).foregroundStyle(Color.soft).lineLimit(1).minimumScaleFactor(0.6)
            }
        } else {
            Text(live.spot).font(.soraFixed(side * 0.2, .bold)).lineLimit(3).minimumScaleFactor(0.4).padding(.top, side * 0.04)
        }
    }
}

/// Like the sticker a garage leaves on the windshield.
struct ServiceFace: View {
    let note: ServiceNote
    let glow: Glow
    @Environment(\.widgetRenderingMode) private var mode

    private var title: String { note.title.isEmpty ? String(localized: "Oil change") : note.title }
    private var day: String? { note.day?.date().formatted(.dateTime.month(.abbreviated).day().year()) }

    var body: some View {
        Face { side in
            VStack(spacing: 0) {
                Text(title).font(.soraFixed(side * 0.115)).foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.55)
                    .padding(.horizontal, side * 0.1).frame(maxWidth: .infinity).frame(height: side * 0.3)
                    .background {
                        if mode != .accented {
                            LinearGradient(colors: [Color(hex: glow.nameColors.0), Color(hex: glow.nameColors.1)], startPoint: .leading, endPoint: .trailing)
                        }
                    }
                VStack(spacing: side * 0.01) {
                    if let mileage = note.mileage {
                        Text(mileage.formatted()).font(.soraFixed(side * 0.25, .bold))
                        Text(note.unit).font(.soraFixed(side * 0.11)).foregroundStyle(Color.soft)
                        if let day { Text("or \(day)").font(.soraFixed(side * 0.09, .regular)).foregroundStyle(Color.soft) }
                    } else if let day {
                        Text(day).font(.soraFixed(side * 0.17, .bold))
                    }
                }
                .lineLimit(1).minimumScaleFactor(0.5).padding(.horizontal, side * 0.08).frame(maxHeight: .infinity)
            }
        }
        .accessibilityElement()
        .accessibilityLabel([title, note.mileage.map { "\($0.formatted()) \(note.unit)" }, day].compactMap(\.self).joined(separator: ", "))
    }
}

struct FactsFace: View {
    let facts: CarFacts
    let glow: Glow
    var body: some View {
        let rows = facts.rows
        Face { side in
            VStack(spacing: side * 0.055) {
                ForEach(rows, id: \.name) { row in
                    HStack(alignment: .firstTextBaseline, spacing: side * 0.04) {
                        Text(row.name).font(.soraFixed(side * 0.085)).foregroundStyle(glow.color).layoutPriority(1)
                        Spacer(minLength: 0)
                        Text(row.value).font(.soraFixed(side * (rows.count > 2 ? 0.115 : 0.15), .bold))
                    }
                    .lineLimit(1).minimumScaleFactor(0.5)
                }
            }
            .padding(side * 0.1)
        }
        .accessibilityElement().accessibilityLabel(rows.map { "\($0.name) \($0.value)" }.joined(separator: ", "))
    }
}
