import SwiftUI

struct FitPhotoView: View {
    let draft: DraftPhoto
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var look: PhotoLook
    @State private var start: PhotoLook?
    /// The time of day the preview shows, for the sky that follows the clock.
    @State private var part = DayPart(at: .now)
    @State private var saving = false
    @State private var failed = false
    @State private var showsPlus = false

    init(draft: DraftPhoto) {
        self.draft = draft
        _look = State(initialValue: draft.look ?? PhotoLook(scene: draft.cutout == nil ? nil : .night, glow: draft.suggestedGlow))
    }

    private var needsPlus: Bool { !model.setup.hasPlus && look.scene?.needsPlus == true }

    var body: some View {
        Page(title: String(localized: "Fit your photo"), pinned: AnyView(pinnedPicture)) {
            VStack(alignment: .leading, spacing: 16) {
                if draft.cutout == nil {
                    Text("No car was found in this photo, so your background stays. A photo of the whole car works best.")
                        .font(.sora(15)).foregroundStyle(Color.soft)
                } else {
                    Text("Scene").font(.sora(17, .semibold)).accessibilityAddTraits(.isHeader)
                    scenes
                    if look.scene == .sky { times }
                    if look.scene?.hasTwoViews == true { views }
                }
                Color.line.frame(height: 1)
                Text("Glow color").font(.sora(17, .semibold))
                GlowPicker(glow: $look.glow)
            }
            .padding(18).background(Color.card, in: .rect(cornerRadius: 24))
        } footer: {
            VStack(spacing: 12) {
                if needsPlus {
                    Text("This scene is part of Plus. The ones without a lock are free.").font(.sora(15)).foregroundStyle(Color.soft).multilineTextAlignment(.center)
                    Button("Use it with Plus") { model.wanted = .photo; showsPlus = true }.buttonStyle(MainButton(fill: Glow.pink.color))
                } else {
                    Button(saving ? "Saving" : "Looks good") { save() }.buttonStyle(MainButton()).disabled(saving)
                }
            }
        }
        .onChange(of: look.scene == nil) {
            look.zoom = 1
            look.offset = .zero
        }
        .roomForTheClock()
        .textSizeLimit()
        .fullScreenCover(isPresented: $showsPlus) { PlusView() }
        .onChange(of: model.setup.hasPlus) { _, isOn in
            // They paid for this scene, so it goes straight onto the widget.
            if isOn, showsPlus { showsPlus = false; save() }
        }
        .alert("The photo could not be saved", isPresented: $failed) { Button("OK") {} } message: {
            Text("Your iPhone may be out of space.")
        }
    }

    private var scenes: some View {
        let all: [Backdrop?] = [nil] + Backdrop.allCases
        return ScrollViewReader { page in
            ScrollView(.horizontal, showsIndicators: false) {
                Grid(alignment: .top, horizontalSpacing: 12, verticalSpacing: 16) {
                    ForEach(0..<2) { row in
                        GridRow {
                            ForEach(Array(stride(from: row, to: all.count, by: 2)), id: \.self) { place in
                                if let backdrop = all[place] {
                                    scene(backdrop, backdrop.title) { SceneTile(scene: backdrop, car: draft, glow: look.glow, view: look.view) }
                                } else {
                                    scene(nil, String(localized: "My own")) { Image(uiImage: draft.photo).resizable().scaledToFill() }
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 18).padding(.vertical, 4)
            }
            .padding(.horizontal, -18)
            .onAppear { if let chosen = look.scene { page.scrollTo(chosen.id, anchor: .center) } }
        }
    }

    /// A road has to run along a car that is seen from the side, and away behind one that is seen from the front.
    private var views: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("How does your car stand in the photo?").font(.sora(15)).foregroundStyle(Color.soft)
            HStack(spacing: 6) {
                ForEach(CarView.allCases) { view in
                    choice(view == .side ? String(localized: "From the side") : String(localized: "From the front"), isChosen: view == shownView) { look.view = view }
                }
            }
        }
    }
    private var shownView: CarView { look.view ?? draft.cutout.map { CarView(width: $0.size.width, height: $0.size.height) } ?? .side }

    private func choice(_ title: String, isChosen: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(.sora(14, .semibold)).foregroundStyle(isChosen ? Color.night : Color.ink)
                .lineLimit(1).minimumScaleFactor(0.6).padding(.horizontal, 4)
                .frame(maxWidth: .infinity, minHeight: 44).background(isChosen ? Color.ink : Color.chip, in: .rect(cornerRadius: 12))
        }
        .buttonStyle(.plain).accessibilityAddTraits(isChosen ? .isSelected : [])
    }

    /// Lets people see the whole day before they choose this scene.
    private var times: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("The sky over your car follows the time of day.").font(.sora(15)).foregroundStyle(Color.soft)
            HStack(spacing: 6) {
                ForEach(DayPart.allCases) { time in
                    choice(time.title, isChosen: part == time) { part = time }
                }
            }
        }
    }

    private func scene(_ scene: Backdrop?, _ name: String, @ViewBuilder picture: () -> some View) -> some View {
        let chosen = look.scene == scene, locked = scene?.needsPlus == true && !model.setup.hasPlus
        return Button { look.scene = scene } label: {
            VStack(spacing: 8) {
                Color.clear.frame(width: 84, height: 84).overlay { picture() }.clipShape(.rect(cornerRadius: 20, style: .continuous))
                    .overlay { RoundedRectangle(cornerRadius: 23, style: .continuous).stroke(Color.ink, lineWidth: 2.5).padding(-4).opacity(chosen ? 1 : 0) }
                    .overlay(alignment: .bottomTrailing) {
                        if locked {
                            Image(systemName: "lock.fill").font(.system(size: 11, weight: .semibold)).foregroundStyle(Color.ink)
                                .frame(width: 24, height: 24).background(Color.night, in: .circle).padding(5)
                        }
                    }
                // A name of one word gets smaller instead of breaking in the middle.
                Text(name).font(.sora(14, .semibold)).multilineTextAlignment(.center)
                    .lineLimit(name.contains(" ") ? 3 : 1).minimumScaleFactor(0.6)
            }
            .frame(width: 96).contentShape(.rect)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(locked ? String(localized: "\(name), part of Plus") : name)
        }
        .buttonStyle(.plain)
        .id(scene?.id ?? "own")
        .accessibilityAddTraits(chosen ? .isSelected : [])
    }

    /// Stays in view, so every scene and color shows on the car the moment it is chosen. Smaller on a short screen.
    private var pinnedPicture: some View {
        VStack(spacing: 12) {
            picture.frame(width: min(240, (UIApplication.shared.window?.bounds.height ?? 852) * 0.26))
            Text("Drag or pinch to fit").font(.sora(15)).foregroundStyle(Color.soft)
        }
        .frame(maxWidth: .infinity)
    }

    private var picture: some View {
        GeometryReader { box in
            let side = box.size.width
            Canvas { context, size in
                context.withCGContext { PhotoScene.draw(draft, look: look, in: $0, side: size.width, part: part) }
            }
            .clipShape(.rect(cornerRadius: 18))
            .highPriorityGesture(fitting(side: side))
        }
        .environment(\.layoutDirection, .leftToRight)  // the photo follows the finger in every language
        .aspectRatio(1, contentMode: .fit)
        .overlay { Corners().stroke(Color.ink, style: StrokeStyle(lineWidth: 5, lineCap: .round)).padding(-3).allowsHitTesting(false) }
        .accessibilityElement().accessibilityLabel("Your photo in the widget")
        .accessibilityAdjustableAction { direction in
            look.zoom *= direction == .increment ? 1.15 : 1 / 1.15
            look = look.kept(inside: draft)
        }
    }

    private func fitting(side: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 1).simultaneously(with: MagnifyGesture())
            .onChanged { value in
                let from = start ?? look
                start = from
                var next = look
                next.zoom = from.zoom * (value.second?.magnification ?? 1)
                let move = value.first?.translation ?? .zero
                next.offset = CGSize(width: from.offset.width + move.width / side, height: from.offset.height + move.height / side)
                look = next.kept(inside: draft)
            }
            .onEnded { _ in start = nil }
    }

    private func save() {
        guard !saving else { return }
        saving = true
        Task {
            if await model.addPhoto(draft, look: look) {
                model.started = true
                model.path = []
                dismiss()
            } else {
                failed = true
            }
            saving = false
        }
    }
}

private struct Corners: Shape {
    func path(in box: CGRect) -> Path {
        var path = Path()
        let radius: CGFloat = 20, reach: CGFloat = 34
        for (x, y, dx, dy) in [(box.minX, box.minY, 1.0, 1.0), (box.maxX, box.minY, -1, 1),
                               (box.minX, box.maxY, 1, -1), (box.maxX, box.maxY, -1, -1)] as [(CGFloat, CGFloat, CGFloat, CGFloat)] {
            path.move(to: CGPoint(x: x, y: y + reach * dy))
            path.addLine(to: CGPoint(x: x, y: y + radius * dy))
            path.addQuadCurve(to: CGPoint(x: x + radius * dx, y: y), control: CGPoint(x: x, y: y))
            path.addLine(to: CGPoint(x: x + reach * dx, y: y))
        }
        return path
    }
}
