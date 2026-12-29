import SwiftUI

/// The Drive widget: starts and stops a drive, and explains how a drive can start and stop by itself.
struct DriveView: View {
    @Environment(AppModel.self) private var model

    private var setup: Setup { model.setup }
    private var glow: Binding<Glow> {
        Binding { setup.glow(for: .drive) } set: { new in model.update { $0.setGlow(new, for: .drive) } }
    }

    /// Apple moved automations around in iOS 27. `ShortcutsTests` walks through both versions.
    private var steps: [(title: LocalizedStringResource, detail: LocalizedStringResource)] {
        if #available(iOS 27, *) {
            [
                ("Open Shortcuts", "It is Apple’s own app. Tap the plus, then Automation."),
                ("Pick CarPlay", "It should say that it runs when CarPlay connects."),
                ("Add Start drive", "Search for Carglance to find it."),
                ("Let it run on its own", "Tap the info button, then Privacy. Turn on Allow Running When Locked."),
                ("Do it again for the end", "This time let it run when CarPlay disconnects, and add Stop drive."),
            ]
        } else {
            [
                ("Open Shortcuts", "It is Apple’s own app. Tap Automation, then New Automation or the plus."),
                ("Pick CarPlay", "Choose Connects and Run Immediately."),
                ("Add Start drive", "Search for Carglance to find it."),
                ("Do it again for the end", "This time choose Disconnects, and add Stop drive."),
            ]
        }
    }

    var body: some View {
        // Counts on while the page is open.
        TimelineView(.everyMinute) { _ in
            Page(title: WidgetKindID.drive.title) {
                VStack(alignment: .leading, spacing: 26) {
                    WidgetFace(kind: .drive, setup: setup, date: .now).frame(width: 200, height: 200)
                        .clipShape(.rect(cornerRadius: 45, style: .continuous))
                        .shadow(color: glow.wrappedValue.color.opacity(0.45), radius: 22)
                        .frame(maxWidth: .infinity).padding(.top, 26)
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Tap the widget when you set off. After two hours it says that it is time for a break.")
                        Text("A stop of less than 10 minutes counts as the same drive.")
                    }
                    .font(.sora(17)).lineSpacing(4)
                    .padding(.top, 14) // clear of the glow, which makes words harder to read
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Let it start and stop by itself").font(.sora(20, .semibold)).accessibilityAddTraits(.isHeader)
                        StepList(steps: steps)
                    }
                    ColorPart(glow: glow, isForAll: !setup.hasPlus)
                }
            } footer: {
                if setup.live.driven(at: .now) == nil {
                    Button("Start drive") { model.updateLive { $0.startDrive(at: .now) } }.buttonStyle(MainButton())
                } else {
                    Button("Stop drive") { model.updateLive { $0.stopDrive(at: .now) } }.buttonStyle(MainButton())
                }
            }
        }
    }
}

/// The Parking widget: where the car is and until when it is paid.
struct ParkingView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.screen) private var screen
    @Environment(\.scenePhase) private var phase
    @State private var spot: String
    @State private var ends: Date?
    /// The time chosen with one of the buttons.
    @State private var minutes: Int?

    init(live: Live) {
        _spot = State(initialValue: live.spot)
        _ends = State(initialValue: live.meter(at: .now))
    }

    private var place: String { spot.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var saved: Live { model.setup.live }
    private var hasChanged: Bool { place != saved.spot || ends != saved.meter(at: .now) }
    private var isEmpty: Bool { place.isEmpty && ends == nil }
    private var glow: Binding<Glow> {
        Binding { model.setup.glow(for: .parking) } set: { new in model.update { $0.setGlow(new, for: .parking) } }
    }
    private var draft: Live {
        // The time that was already running goes on.
        if ends == saved.meterEnds, saved.meterEnds != nil {
            var live = saved
            live.spot = place
            return live
        }
        var live = Live()
        live.park(at: place, from: .now, until: ends)
        return live
    }

    var body: some View {
        Page(title: WidgetKindID.parking.title) {
            VStack(alignment: .leading, spacing: 26) {
                TimelineView(.everyMinute) { _ in
                    ParkingFace(live: draft, date: .now, glow: glow.wrappedValue).frame(width: 200, height: 200)
                        .clipShape(.rect(cornerRadius: 45, style: .continuous))
                        .shadow(color: glow.wrappedValue.color.opacity(0.45), radius: 34)
                }
                .frame(maxWidth: .infinity).padding(.top, 26)
                WordField("Where is your car?", text: $spot, limit: 24, prompt: "Level 3, C12")
                VStack(alignment: .leading, spacing: 14) {
                    Text("Time on the meter").font(.sora(20, .semibold)).accessibilityAddTraits(.isHeader)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            Chip(title: String(localized: "None"), isChosen: ends == nil) { (ends, minutes) = (nil, nil) }
                            ForEach([30, 60, 120, 180, 240], id: \.self) { length in
                                Chip(title: spell(minutes: length, .abbreviated), isChosen: minutes == length) {
                                    (ends, minutes) = (Date.now.addingTimeInterval(Double(length) * 60), length)
                                }
                            }
                        }
                        .padding(.horizontal, 24)
                    }
                    .padding(.horizontal, -24)
                    if let ends {
                        DatePicker(selection: Binding { ends } set: { pick($0) }, displayedComponents: .hourAndMinute) {
                            Text("Ends at").font(.sora(17, .semibold))
                        }
                        .formLine()
                    }
                    Text("The widget counts down. There is no alarm. Starting a drive clears it.").font(.sora(15)).foregroundStyle(Color.soft)
                }
                ColorPart(glow: glow, isForAll: !model.setup.hasPlus)
            }
        } footer: {
            HStack(spacing: 12) {
                if saved.isParked(at: .now) {
                    Button("End parking") { model.updateLive { $0.leaveSpot() }; model.leave(screen) }
                        .buttonStyle(MainButton(fill: Color(hex: 0x2F2678), text: .ink))
                }
                Button("Save") { save(); model.leave(screen) }.buttonStyle(MainButton()).disabled(isEmpty)
            }
        }
        // iPhone may close the app at any time after this, so nothing typed gets lost.
        .onChange(of: phase) { _, now in if now != .active, !isEmpty { save() } }
        // A tap on the widget in the car may have ended it.
        .onChange(of: saved) { _, live in (spot, ends) = (live.spot, live.meter(at: .now)) }
        .scrollDismissesKeyboard(.interactively)
    }

    /// A time earlier than now is meant for tomorrow.
    private func pick(_ time: Date) {
        let clock = Calendar.current.dateComponents([.hour, .minute], from: time)
        ends = Calendar.current.nextDate(after: .now, matching: clock, matchingPolicy: .nextTime)
        minutes = nil
    }

    private func save() {
        guard hasChanged else { return }
        let live = draft
        model.updateLive { $0 = live }
    }
}
