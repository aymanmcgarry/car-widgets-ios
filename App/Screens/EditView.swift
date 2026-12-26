import SwiftUI

/// Changes the clock or the name. The big preview is exactly what the widget will show.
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
    private var isIncomplete: Bool { kind == .name && trimmed(draft.carName).isEmpty }
    private var glow: Binding<Glow> {
        Binding { draft.glow(for: kind) } set: { draft.setGlow($0, for: kind) }
    }

    var body: some View {
        Page(title: kind.title) {
            VStack(alignment: .leading, spacing: 26) {
                preview.frame(maxWidth: .infinity).padding(.vertical, 26)
                switch kind {
                case .clock: styles
                case .name: WordField("Your car’s name", text: $draft.carName, limit: 18, prompt: "Midnight")
                case .photo, .dates: EmptyView()
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text("Color").font(.sora(20, .semibold)).accessibilityAddTraits(.isHeader)
                    GlowPicker(glow: glow)
                    if !model.setup.hasPlus, !kind.needsPlus {
                        Text("One color for all your widgets. Plus gives each its own.").font(.sora(15)).foregroundStyle(Color.soft)
                    }
                }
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
                    Button("Save") { save(); model.leave(screen) }.buttonStyle(MainButton())
                }
            }
            .disabled(isIncomplete)
        }
        // iPhone may close the app at any time after this, so nothing typed gets lost.
        .onChange(of: phase) { _, now in if now != .active, !isIncomplete { save() } }
        .scrollDismissesKeyboard(.interactively)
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

    private func trimmed(_ text: String) -> String { text.trimmingCharacters(in: .whitespacesAndNewlines) }

    private func save() {
        model.update { setup in
            switch kind {
            case .clock:
                setup.clockStyle = draft.clockStyle
                if setup.hasPlus { setup.widgetGlow["clock"] = draft.glow(for: .clock) } else { setup.glow = draft.glow }
            case .name:
                setup.carName = trimmed(draft.carName)
                setup.widgetGlow["name"] = draft.glow(for: .name)
            case .photo, .dates: break
            }
        }
    }

    /// What they set up is kept, so it is ready the moment Plus is on.
    private func openPlus() {
        save()
        model.openPlus(for: kind)
    }
}
