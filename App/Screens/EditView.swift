import SwiftUI

/// Changes what stands on the photo, the clock or the car card. The big preview is exactly what the widget will show.
struct EditView: View {
    let kind: WidgetKindID
    @Environment(AppModel.self) private var model
    @Environment(\.screen) private var screen
    @Environment(\.scenePhase) private var phase
    @State private var draft: Setup

    init(kind: WidgetKindID, setup: Setup, style: ClockStyle? = nil) {
        self.kind = kind
        var draft = setup
        // Plus widgets can be tried in full before paying.
        if kind.needsPlus { draft.hasPlus = true }
        if !setup.hasPlus { draft.clockStyle = .ring }
        if let style { draft.clockStyle = style }
        _draft = State(initialValue: draft)
    }

    private var needsPlus: Bool {
        !model.setup.hasPlus && (kind.needsPlus || (kind == .clock && draft.clockStyle.needsPlus))
    }
    /// Something that was saved before may be emptied again.
    private var isIncomplete: Bool {
        switch kind {
        case .service: service.wrappedValue.isEmpty && facts.isEmpty && model.setup.isUnset(.service)
        default: false
        }
    }
    private var service: Binding<ServiceNote> {
        Binding { draft.service ?? ServiceNote(inKilometers: ServiceNote.usesKilometers) } set: { draft.service = $0 }
    }
    private var facts: CarFacts {
        let typed = draft.facts
        return CarFacts(front: trimmed(typed.front), rear: trimmed(typed.rear), fuel: trimmed(typed.fuel), height: trimmed(typed.height))
    }
    private var glow: Binding<Glow> {
        Binding { draft.glow(for: kind) } set: { draft.setGlow($0, for: kind) }
    }

    var body: some View {
        Page(title: kind.title) {
            VStack(alignment: .leading, spacing: 26) {
                preview.frame(maxWidth: .infinity).padding(.vertical, 26)
                switch kind {
                case .clock: styles
                case .photo: photoFields
                case .service:
                    part("Next service") { serviceFields }
                    part("Good to know") { factFields }
                case .dates, .weather, .drive, .parking: EmptyView()
                }
                // The photo has its own glow, from the page where it is fitted.
                if kind != .photo { ColorPart(glow: glow, isForAll: !model.setup.hasPlus && !kind.needsPlus) }
            }
        } footer: {
            VStack(spacing: 12) {
                if needsPlus {
                    Text(kind == .clock ? "This style is part of Plus. Ring is free."
                                        : "Try it as long as you like. Plus lets you add it to your car or phone.")
                        .font(.sora(15)).foregroundStyle(Color.soft).multilineTextAlignment(.center)
                    Button(kind == .clock ? "Use it with Plus" : "Add it with Plus") { openPlus() }
                        .buttonStyle(MainButton(fill: Glow.pink.color))
                } else {
                    Button("Save") { save(); model.leave(screen) }.buttonStyle(MainButton()).disabled(isIncomplete)
                }
            }
        }
        // iPhone may close the app at any time after this, so nothing typed gets lost.
        .onChange(of: phase) { _, now in if now != .active, !isIncomplete { save() } }
        .scrollDismissesKeyboard(.interactively)
    }

    private func part(_ title: LocalizedStringResource, @ViewBuilder _ fields: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title).font(.sora(20, .semibold)).accessibilityAddTraits(.isHeader)
            fields()
        }
    }

    private var photoFields: some View {
        VStack(spacing: 12) {
            WordField("Your car’s name", text: $draft.carName, limit: 18, prompt: "Midnight")
            line("Show the name", $draft.photoWords.name)
            line("Show the time", $draft.photoWords.time)
            line("Show the date", $draft.photoWords.date)
        }
    }
    private func line(_ title: LocalizedStringResource, _ isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) { Text(title).font(.sora(17, .semibold)) }.tint(Glow.pink.color).formLine()
    }

    private var preview: some View {
        Group {
            if kind == .clock {
                TimelineView(.everyMinute) { ClockFace(date: $0.date, style: draft.clockStyle, glow: draft.glow(for: .clock)) }
            } else {
                WidgetFace(kind: kind, setup: draft)
            }
        }
        .frame(width: 230, height: 230)
        .clipShape(.rect(cornerRadius: 52, style: .continuous))
        .shadow(color: glow.wrappedValue.color.opacity(0.45), radius: 34)
        .animation(.easeOut(duration: 0.2), value: draft)
    }

    private var styles: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Style").font(.sora(20, .semibold)).accessibilityAddTraits(.isHeader)
            ScrollViewReader { row in ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(ClockStyle.allCases) { style in
                        let chosen = style == draft.clockStyle, locked = style.needsPlus && !model.setup.hasPlus
                        Button { draft.clockStyle = style } label: {
                            HStack(spacing: 7) {
                                Text(style.title)
                                if locked { Image(systemName: "lock").font(.system(size: 13, weight: .semibold)) }
                            }
                            .font(.sora(16, .semibold)).foregroundStyle(chosen ? Color.night : Color.ink)
                            .padding(.horizontal, 17).frame(minHeight: 46)
                            .background(chosen ? Color.ink : Color.chip, in: .rect(cornerRadius: 14))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(locked ? String(localized: "\(style.title), part of Plus") : style.title)
                        .accessibilityAddTraits(chosen ? .isSelected : [])
                    }
                }
                .padding(.horizontal, 24)
            }
            .onAppear { row.scrollTo(draft.clockStyle.id, anchor: .center) } }
            .padding(.horizontal, -24)
        }
    }

    private var serviceFields: some View {
        VStack(spacing: 12) {
            WordField("What is due?", text: service.title, limit: 20, prompt: "Oil change")
            WordField("At what mileage?", text: Binding { service.wrappedValue.mileage.map { digits($0) } ?? "" }
                      set: { service.wrappedValue.mileage = ServiceNote.mileage(from: $0) }, limit: 7, prompt: "62500", keyboard: .numberPad)
            Picker("Unit", selection: service.inKilometers) {
                Text("Miles").tag(false)
                Text("Kilometers").tag(true)
            }
            .pickerStyle(.segmented)
            Toggle(isOn: Binding { service.wrappedValue.day != nil }
                   set: { service.wrappedValue.day = $0 ? Day(Calendar.here.date(byAdding: .month, value: 6, to: .now) ?? .now) : nil }) {
                Text("Also by a date").font(.sora(17, .semibold))
            }
            .tint(Glow.pink.color).formLine()
            if let day = service.wrappedValue.day {
                DatePicker(selection: Binding { day.date() } set: { service.wrappedValue.day = Day($0) }, displayedComponents: .date) {
                    Text("Date").font(.sora(17, .semibold))
                }
                .formLine()
            }
        }
    }

    private var factFields: some View {
        VStack(spacing: 12) {
            WordField("Front tires", text: $draft.facts.front, limit: 12, prompt: "35 psi")
            WordField("Rear tires", text: $draft.facts.rear, limit: 12, prompt: "33 psi")
            WordField("Fuel", text: $draft.facts.fuel, limit: 12, prompt: "Unleaded")
            WordField("Height", text: $draft.facts.height, limit: 12, prompt: "6 ft 8 in")
            Text("The right tire pressure is on the sticker inside the driver’s door.").font(.sora(15)).foregroundStyle(Color.soft)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func trimmed(_ text: String) -> String { text.trimmingCharacters(in: .whitespacesAndNewlines) }

    private func save() {
        model.update { setup in
            switch kind {
            case .clock:
                setup.clockStyle = draft.clockStyle
                if setup.hasPlus { setup.widgetGlow["clock"] = draft.glow(for: .clock) } else { setup.glow = draft.glow }
            case .photo:
                setup.carName = trimmed(draft.carName)
                setup.photoWords = draft.photoWords
            case .service:
                var note = service.wrappedValue
                note.title = trimmed(note.title)
                setup.service = note.isEmpty ? nil : note
                setup.facts = facts
                setup.widgetGlow["service"] = draft.glow(for: .service)
            case .dates, .weather, .drive, .parking: break
            }
        }
    }

    /// What they set up is kept, so it is ready the moment Plus is on. Nothing has to be filled in first.
    private func openPlus() {
        save()
        model.openPlus(for: kind)
    }
}
