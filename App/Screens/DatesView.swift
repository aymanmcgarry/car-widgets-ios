import SwiftUI

/// All dates, soonest first. The big preview is what the widget shows now.
struct DatesView: View {
    @Environment(AppModel.self) private var model

    private var setup: Setup { model.setup }
    private var sorted: [CarDate] { setup.dates.sorted { $0.day.date() < $1.day.date() } }
    private var glow: Binding<Glow> {
        Binding { setup.glow(for: .dates) } set: { new in model.update { $0.setGlow(new, for: .dates) } }
    }

    var body: some View {
        Page(title: WidgetKindID.dates.title) {
            VStack(alignment: .leading, spacing: 26) {
                WidgetTile(kind: .dates, setup: setup, side: 200)
                    .shadow(color: glow.wrappedValue.color.opacity(0.45), radius: 34)
                    .frame(maxWidth: .infinity).padding(.top, 26)
                VStack(spacing: 0) {
                    ForEach(sorted) { date in
                        if date.id != sorted.first?.id { Color.line.frame(height: 1) }
                        row(date)
                    }
                }
                .padding(.horizontal, 18).background(Color.card, in: .rect(cornerRadius: 24))
                VStack(alignment: .leading, spacing: 8) {
                    Text("Color").font(.sora(20, .semibold)).accessibilityAddTraits(.isHeader)
                    GlowPicker(glow: glow)
                    if !setup.hasPlus {
                        Text("One color for all your widgets. Plus gives each its own.").font(.sora(15)).foregroundStyle(Color.soft)
                    }
                }
            }
        } footer: {
            if setup.canAddDate {
                Button("Add a date") { model.path.append(.date(nil)) }.buttonStyle(MainButton())
            } else if setup.hasPlus {
                Button("All \(Setup.maxDates) dates added") {}.buttonStyle(MainButton()).disabled(true)
            } else {
                VStack(spacing: 12) {
                    Text("Plus keeps up to \(Setup.maxDates) dates and shows the next one.").font(.sora(15)).foregroundStyle(Color.soft).multilineTextAlignment(.center)
                    Button("Add more with Plus") { model.openPlus(for: .dates) }.buttonStyle(MainButton(fill: Glow.pink.color))
                }
            }
        }
        .onChange(of: setup.dates.isEmpty) { _, isEmpty in if isEmpty { model.path = [] } }
    }

    private func row(_ date: CarDate) -> some View {
        let isShown = setup.shownDates.contains(date), days = CountdownText.days(to: date.day.date(), now: .now)
        return HStack(spacing: 12) {
            Button { model.path.append(.date(date.id)) } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(date.title).font(.sora(17, .semibold))
                        Text(date.when(in: days)).font(.sora(15)).foregroundStyle(days <= 0 && isShown ? Glow.orange.color : Color.soft)
                    }
                    Spacer(minLength: 4)
                    if !isShown { Text("Plus").font(.sora(15, .semibold)).foregroundStyle(Glow.orange.color) }
                    Image(systemName: "chevron.forward").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.soft)
                }
                .multilineTextAlignment(.leading).padding(.vertical, 10).frame(minHeight: 68).contentShape(.rect)
            }
            if days <= 0, isShown {
                Button("Done") { model.finish(date.id) }
                    .font(.sora(15, .semibold)).foregroundStyle(Color.night)
                    .padding(.horizontal, 14).frame(minHeight: 44).background(Color.ink, in: .rect(cornerRadius: 14))
                    .accessibilityLabel("\(date.title), done")
            }
        }
        .buttonStyle(.plain)
    }
}

extension CarDate {
    /// In 12 days, today, 3 days late.
    func when(in days: Int) -> String {
        switch days {
        case 0: String(localized: "Today")
        case 1: String(localized: "Tomorrow")
        case 2...: String(localized: "In \(days) days")
        case -1: repeats == .never ? String(localized: "Yesterday") : String(localized: "1 day late")
        default: repeats == .never ? String(localized: "\(-days) days ago") : String(localized: "\(-days) days late")
        }
    }
}

/// Adds or changes one date.
struct DateView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.screen) private var screen
    @Environment(\.scenePhase) private var phase
    @State private var draft: CarDate
    @State private var picked: Date
    @State private var asksToDelete = false

    init(date: CarDate?) {
        let start = date?.day.date() ?? Calendar.here.date(byAdding: .day, value: 30, to: .now) ?? .now
        _draft = State(initialValue: date ?? CarDate(title: "", day: Day(start), repeats: .year))
        _picked = State(initialValue: start)
    }

    /// What car owners have to remember, in the words of the country the phone is set to.
    private static let ideas: [(title: LocalizedStringResource, repeats: CarDate.Repeats)] = switch Locale.current.region?.identifier {
    case "GB": [("MOT", .year), ("Insurance", .year), ("Road tax", .year), ("Service", .year), ("Road trip", .never)]
    case "AU": [("Rego", .year), ("Insurance", .year), ("Service", .halfYear), ("Road trip", .never)]
    case "CA": [("Registration", .year), ("Insurance", .year), ("Oil change", .halfYear), ("Winter tires", .year), ("Road trip", .never)]
    case "FR": [("Insurance", .year), ("Service", .year), ("Oil change", .year), ("Inspection", .twoYears), ("Road trip", .never)]
    case "DE", "IT", "JP", "KR": [("Registration", .year), ("Insurance", .year), ("Oil change", .year), ("Inspection", .twoYears), ("Road trip", .never)]
    case "US": [("Registration", .year), ("Insurance", .halfYear), ("Oil change", .halfYear), ("Inspection", .year), ("Road trip", .never)]
    default: [("Registration", .year), ("Insurance", .year), ("Oil change", .halfYear), ("Inspection", .year), ("Road trip", .never)]
    }
    private var title: String { draft.title.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var isSaved: Bool { model.setup.dates.contains { $0.id == draft.id } }

    var body: some View {
        Page(title: String(localized: "Date to remember")) {
            VStack(alignment: .leading, spacing: 22) {
                CountdownFace(title: title.isEmpty ? String(localized: "Registration") : title,
                              text: CountdownText(to: picked, now: .now, mustBeDone: draft.repeats != .never), glow: model.setup.glow(for: .dates))
                    .frame(width: 180, height: 180).clipShape(.rect(cornerRadius: 40, style: .continuous))
                    .shadow(color: model.setup.glow(for: .dates).color.opacity(0.45), radius: 34)
                    .frame(maxWidth: .infinity).padding(.vertical, 18)
                ideas
                VStack(spacing: 12) {
                    WordField("What is it?", text: $draft.title, limit: 20, prompt: "Registration")
                    DatePicker(selection: $picked, displayedComponents: .date) { Text("Date").font(.sora(17, .semibold)) }
                        .padding(.horizontal, 18).frame(minHeight: 64).background(Color.card, in: .rect(cornerRadius: 20))
                    HStack {
                        Text("Repeats").font(.sora(17, .semibold)).lineLimit(1).minimumScaleFactor(0.7)
                        Spacer(minLength: 4)
                        Picker("Repeats", selection: $draft.repeats) {
                            ForEach(CarDate.Repeats.allCases) { Text($0.title).tag($0) }
                        }
                        .tint(Color.ink).fixedSize()
                    }
                    .padding(.horizontal, 18).frame(minHeight: 64).background(Color.card, in: .rect(cornerRadius: 20))
                }
                if isSaved {
                    Button("Delete this date") { asksToDelete = true }.buttonStyle(QuietButton())
                }
            }
        } footer: {
            HStack(spacing: 12) {
                if isSaved {
                    Button("Mark as done") { save(); model.finish(draft.id); model.leave(screen) }
                        .buttonStyle(MainButton(fill: Color(hex: 0x2F2678), text: .ink))
                }
                Button("Save") { save(); model.leave(screen) }.buttonStyle(MainButton())
            }
            .disabled(title.isEmpty)
        }
        .onChange(of: picked) { draft.day = Day(picked) }
        // iPhone may close the app at any time after this, so nothing typed gets lost.
        .onChange(of: phase) { _, now in if now != .active, !title.isEmpty { save() } }
        .scrollDismissesKeyboard(.interactively)
        .alert("Delete this date?", isPresented: $asksToDelete) {
            Button("Delete", role: .destructive) {
                model.update { setup in setup.dates.removeAll { $0.id == draft.id } }
                model.leave(screen)
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    private var ideas: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(Self.ideas.indices, id: \.self) { index in
                    let idea = Self.ideas[index], name = String(localized: idea.title), chosen = title == name
                    Button { (draft.title, draft.repeats) = (name, idea.repeats) } label: {
                        Text(name).font(.sora(16, .semibold)).foregroundStyle(chosen ? Color.night : Color.ink)
                            .padding(.horizontal, 17).frame(minHeight: 46)
                            .background(chosen ? Color.ink : Color.chip, in: .rect(cornerRadius: 14))
                    }
                    .buttonStyle(.plain).accessibilityAddTraits(chosen ? .isSelected : [])
                }
            }
            .padding(.horizontal, 24)
        }
        .padding(.horizontal, -24)
    }

    private func save() {
        var done = draft
        done.title = title
        model.update { $0.keep(done) }
    }
}
