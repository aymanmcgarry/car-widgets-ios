import SwiftUI

/// Small parts used on many screens.

struct MainButton: ButtonStyle {
    var fill = Color.ink
    var text = Color.night
    @Environment(\.isEnabled) private var isEnabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.sora(18, .semibold)).foregroundStyle(text)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 12).padding(.vertical, 8).frame(maxWidth: .infinity, minHeight: 58)
            .background(fill, in: .rect(cornerRadius: 18))
            .contentShape(.rect)
            .opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.45)
    }
}

struct QuietButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.sora(17, .semibold)).foregroundStyle(Color.ink)
            .frame(maxWidth: .infinity, minHeight: 46)
            .contentShape(.rect)
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

extension View {
    /// Larger than this, long words no longer fit beside the widgets.
    /// A page that opens on top of the app does not get the limit from the page below, so each one sets it again.
    func textSizeLimit() -> some View { dynamicTypeSize(...DynamicTypeSize.accessibility1) }

    /// Moves a button in the top corner aside when an iPad window has its own buttons there.
    func besideWindowButtons() -> some View { containerCornerOffset(.leading) }
}

extension UIApplication {
    var window: UIWindow? { connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }.first }
}

extension View {
    /// On iOS 26.0 a full screen that follows Apple's photo picker loses the room around the clock and at the bottom. This gives it back.
    func roomForTheClock() -> some View { modifier(RoomForTheClock()) }
}

private struct RoomForTheClock: ViewModifier {
    @State private var missing = EdgeInsets()
    func body(content: Content) -> some View {
        content.safeAreaPadding(missing)
            .onGeometryChange(for: EdgeInsets.self) { $0.safeAreaInsets } action: { room in
                let needed = UIApplication.shared.window?.safeAreaInsets ?? .zero
                // With the keyboard open there is more room at the bottom, never less.
                missing = EdgeInsets(top: max(0, needed.top - room.top), leading: 0, bottom: max(0, needed.bottom - room.bottom), trailing: 0)
            }
    }
}

struct RoundIcon: View {
    let name: String
    var fill = Color.chip
    var tint = Color.ink
    var body: some View {
        Image(systemName: name).font(.system(size: 17, weight: .semibold)).foregroundStyle(tint)
            .frame(width: 44, height: 44).background(fill, in: .circle)
    }
}

/// A dark page with a round back button.
struct Page<Content: View, Footer: View>: View {
    var title = ""
    /// Stays in view under the title while the page scrolls.
    var pinned: AnyView?
    @ViewBuilder let content: Content
    @ViewBuilder let footer: Footer
    @Environment(\.dismiss) private var dismiss
    @Environment(\.screen) private var screen
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            content.padding(.horizontal, 24).padding(.bottom, 20).frame(maxWidth: .infinity, alignment: .leading)
                .background(TopStaysTappable())
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            // An empty footer would let its background fill the whole page.
            if Footer.self != EmptyView.self {
                footer.padding(.horizontal, 24).padding(.top, 10).padding(.bottom, 8).background(Color.night)
            }
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            VStack(spacing: 0) {
                ZStack {
                    Text(title).font(.sora(17, .semibold)).accessibilityAddTraits(.isHeader)
                    HStack {
                        // The path is changed directly, so a second quick tap on a page that is already leaving does nothing.
                        // Pages that open on top of the app are not on it.
                        Button { if screen == nil { dismiss() } else { model.leave(screen) } } label: { RoundIcon(name: "chevron.backward") }.accessibilityLabel("Back")
                            .besideWindowButtons()
                        Spacer()
                    }
                }
                .padding(.horizontal, 20).padding(.vertical, 8)
                if let pinned { pinned.padding(.top, 6).padding(.bottom, 14) }
            }
            .background {
                // Solid behind the title, so what scrolls below never mixes with it.
                LinearGradient(stops: [.init(color: .night, location: pinned == nil ? 0.85 : 0.96), .init(color: .night.opacity(0), location: 1)],
                               startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            }
        }
        .background(Color.night.ignoresSafeArea())
        .foregroundStyle(Color.ink)
        .toolbar(.hidden, for: .navigationBar)
        .background(SwipeBack())
    }
}

/// Hiding Apple's top bar also turns off swiping back. This turns it on again.
private struct SwipeBack: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> Controller { Controller() }
    func updateUIViewController(_ controller: Controller, context: Context) {}

    final class Controller: UIViewController, UIGestureRecognizerDelegate {
        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            navigationController?.interactivePopGestureRecognizer?.delegate = self
        }
        func gestureRecognizerShouldBegin(_ gesture: UIGestureRecognizer) -> Bool {
            (navigationController?.viewControllers.count ?? 0) > 1
        }
    }
}

/// A tap at the very top of the screen scrolls a page up. On the outer screen of an iPhone Duo the clock stands at the side,
/// so our own buttons are at the very top, and a tap on Back only scrolled the page. There the buttons go first.
struct TopStaysTappable: View {
    @Environment(AppModel.self) private var model
    var body: some View { ScrollsToTop(isOn: !model.buttonsAreAtTheTop) }
}

/// Tells the page around it whether a tap at the very top scrolls it up.
private struct ScrollsToTop: UIViewRepresentable {
    let isOn: Bool

    func makeUIView(context: Context) -> Finder { Finder() }
    func updateUIView(_ finder: Finder, context: Context) { finder.isOn = isOn }

    final class Finder: UIView {
        var isOn = true { didSet { apply() } }
        override func didMoveToWindow() { super.didMoveToWindow(); apply() }

        private func apply() {
            var above = superview
            while let view = above, !(view is UIScrollView) { above = view.superview }
            (above as? UIScrollView)?.scrollsToTop = isOn
        }
    }
}

struct Heading: View {
    let text: LocalizedStringResource
    var body: some View {
        Text(text).font(.sora(32, .semibold, relativeTo: .largeTitle)).tight(-1.2)
            .fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
    }
}

/// A box to type a few words in.
struct WordField: View {
    let label: LocalizedStringResource
    @Binding var text: String
    let limit: Int
    let prompt: LocalizedStringResource
    var keyboard = UIKeyboardType.default
    @FocusState private var typing: Bool

    init(_ label: LocalizedStringResource, text: Binding<String>, limit: Int, prompt: LocalizedStringResource, keyboard: UIKeyboardType = .default) {
        (self.label, _text, self.limit, self.prompt, self.keyboard) = (label, text, limit, prompt, keyboard)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.sora(15)).foregroundStyle(Color.soft)
            TextField(String(localized: label), text: $text, prompt: Text(prompt).foregroundStyle(Color.soft.opacity(0.6)))
                .font(.sora(20, .semibold)).submitLabel(.done).keyboardType(keyboard).focused($typing).accessibilityLabel(Text(label))
                .onChange(of: text) { _, new in
                    if new.count > limit { text = String(new.prefix(limit)) }
                }
        }
        .padding(.horizontal, 18).padding(.vertical, 12).background(Color.card, in: .rect(cornerRadius: 20))
        .contentShape(.rect).onTapGesture { typing = true }
    }
}

/// A widget at its real shape.
struct WidgetTile: View {
    let kind: WidgetKindID
    let setup: Setup
    let side: CGFloat
    var body: some View {
        WidgetFace(kind: kind, setup: setup).frame(width: side, height: side)
            .clipShape(.rect(cornerRadius: side * 0.225, style: .continuous))
    }
}

struct GlowPicker: View {
    @Binding var glow: Glow
    var body: some View {
        HStack {
            ForEach(Glow.allCases) { option in
                Button { glow = option } label: {
                    Circle().fill(option.color).frame(width: 36, height: 36)
                        .overlay { Circle().stroke(Color.ink, lineWidth: 2.5).padding(-5).opacity(option == glow ? 1 : 0) }
                        .frame(height: 48).frame(maxWidth: .infinity).contentShape(.rect)
                }
                .accessibilityLabel(option.name)
                .accessibilityAddTraits(option == glow ? .isSelected : [])
            }
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: glow)
    }
}

/// The color of one widget. Without Plus, one color is used everywhere.
struct ColorPart: View {
    @Binding var glow: Glow
    let isForAll: Bool
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Color").font(.sora(20, .semibold)).accessibilityAddTraits(.isHeader)
            GlowPicker(glow: $glow)
            if isForAll {
                Text("One color for all your widgets. Plus gives each its own.").font(.sora(15)).foregroundStyle(Color.soft)
            }
        }
    }
}

/// A button that is one of a few choices.
struct Chip: View {
    let title: String
    let isChosen: Bool
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(title).font(.sora(16, .semibold)).foregroundStyle(isChosen ? Color.night : Color.ink)
                .padding(.horizontal, 17).frame(minHeight: 46)
                .background(isChosen ? Color.ink : Color.chip, in: .rect(cornerRadius: 14))
        }
        .buttonStyle(.plain).accessibilityAddTraits(isChosen ? .isSelected : [])
    }
}

/// A line in a form, as large as a box to type in.
extension View {
    func formLine() -> some View {
        padding(.horizontal, 18).frame(minHeight: 64).background(Color.card, in: .rect(cornerRadius: 20))
    }
}

struct StepList: View {
    let steps: [(title: LocalizedStringResource, detail: LocalizedStringResource)]
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(steps.indices, id: \.self) { index in
                HStack(alignment: .top, spacing: 16) {
                    Text("\(index + 1)").font(.sora(18, .semibold)).minimumScaleFactor(0.6).foregroundStyle(Color.night)
                        .frame(width: 40, height: 40).background(Glow.pink.color, in: .circle)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(steps[index].title).font(.sora(18, .semibold))
                        Text(steps[index].detail).font(.sora(16)).foregroundStyle(Color.soft)
                    }
                    .padding(.top, 7)
                }
                .padding(.bottom, index == steps.count - 1 ? 0 : 22)
                .background(alignment: .topLeading) {
                    if index < steps.count - 1 { Color.line.frame(width: 2).padding(.leading, 19).padding(.top, 40) }
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}

/// The night scene with the person's car, or the sample car before they add one.
struct Hero: View {
    let image: UIImage?
    let glow: Glow
    static let sample = DraftPhoto(photo: UIImage(), cutout: UIImage(named: "SampleCar"), suggestedGlow: .pink)

    var body: some View {
        GeometryReader { box in
            let side = max(box.size.width, box.size.height)
            Group {
                if let image {
                    Image(uiImage: image).resizable().scaledToFill()
                } else {
                    Canvas { context, size in
                        context.withCGContext {
                            PhotoScene.draw(Hero.sample, look: PhotoLook(glow: glow), in: $0, side: size.width)
                        }
                    }
                }
            }
            .frame(width: side, height: side)
            .frame(width: box.size.width, height: box.size.height)
        }
        .clipped()
        .mask(LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.3),
                                     .init(color: .black, location: 0.72), .init(color: .clear, location: 1)],
                             startPoint: .top, endPoint: .bottom))
        .accessibilityHidden(true)
    }
}

extension View {
    /// Fills the width of the screen, also where the clock sits beside the page, as on the cover of an iPhone Duo.
    /// What is laid on top of it stays clear of that clock.
    func toTheSides(height: CGFloat) -> some View {
        Color.clear.frame(height: height).background { ignoresSafeArea(.container, edges: .horizontal) }
    }
}

/// A plain drawing of a car screen with the person's own widgets on it.
struct CarScreen: View {
    let setup: Setup
    let kinds: [WidgetKindID]
    /// Height of the whole screen. The rest follows from it.
    let height: CGFloat

    var body: some View {
        let gap = height * 0.05, tile = (height - gap * 3) / 2
        HStack(spacing: gap) {
            VStack(spacing: gap * 0.9) {
                icon("phone.fill", 0x33C759)
                icon("location.fill", 0x3B8BFF)
                icon("music.note", 0xFF4F7B)
                Spacer(minLength: 0)
                Image(systemName: "square.grid.2x2.fill").font(.system(size: height * 0.09)).foregroundStyle(Color.ink)
            }
            .frame(width: height * 0.12)
            ForEach(Array(stride(from: 0, to: kinds.count, by: 2)), id: \.self) { column in
                VStack(spacing: gap) {
                    ForEach(kinds[column..<min(column + 2, kinds.count)]) { WidgetTile(kind: $0, setup: setup, side: tile) }
                }
            }
            map.clipShape(.rect(cornerRadius: height * 0.07)).frame(width: height * 0.9)
        }
        .padding(gap)
        .frame(height: height)
        .background(Color(hex: 0x08070F), in: .rect(cornerRadius: height * 0.1))
        .overlay { RoundedRectangle(cornerRadius: height * 0.1).stroke(Color(hex: 0x34324A), lineWidth: 1.5) }
        .fixedSize()
        .accessibilityElement().accessibilityLabel("Picture of a car screen with your widgets")
    }

    private func icon(_ name: String, _ color: UInt32) -> some View {
        Image(systemName: name).font(.system(size: height * 0.055, weight: .semibold)).foregroundStyle(.white)
            .frame(width: height * 0.115, height: height * 0.115)
            .background(Color(hex: color), in: .rect(cornerRadius: height * 0.03))
    }

    private var map: some View {
        Canvas { context, size in
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(hex: 0x262A3D)))
            func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * size.width, y: y * size.height) }
            var roads = Path()
            for step in 0..<5 {
                let place = CGFloat(step) * 0.26
                roads.move(to: point(place, -0.1)); roads.addLine(to: point(place - 0.15, 1.1))
                roads.move(to: point(-0.1, place)); roads.addLine(to: point(1.1, place + 0.12))
            }
            context.stroke(roads, with: .color(Color(hex: 0x3A4058)), lineWidth: size.width * 0.022)
            var route = Path()
            route.move(to: point(0.45, 0.78)); route.addLine(to: point(0.49, 0.6))
            route.addLine(to: point(0.72, 0.63)); route.addLine(to: point(0.79, 0.12))
            context.stroke(route, with: .color(Glow.pink.color),
                           style: StrokeStyle(lineWidth: size.width * 0.035, lineCap: .round, lineJoin: .round))
            let dot = CGRect(x: 0.45 * size.width - size.width * 0.05, y: 0.78 * size.height - size.width * 0.05,
                             width: size.width * 0.1, height: size.width * 0.1)
            context.fill(Path(ellipseIn: dot), with: .color(.white))
            context.fill(Path(ellipseIn: dot.insetBy(dx: size.width * 0.02, dy: size.width * 0.02)), with: .color(Glow.pink.color))
        }
    }
}

/// A plain drawing of a Home Screen with the person's own widgets on it.
struct PhoneScreen: View {
    let setup: Setup
    let width: CGFloat
    var body: some View {
        let tile = width * 0.4
        VStack(spacing: width * 0.06) {
            Capsule().fill(.black).frame(width: width * 0.28, height: width * 0.075)
            HStack(spacing: width * 0.07) {
                WidgetTile(kind: .photo, setup: setup, side: tile)
                WidgetTile(kind: .clock, setup: setup, side: tile)
            }
            HStack(spacing: width * 0.07) {
                ForEach([0x38A6FF, 0xFFB81F, 0x33C78F, 0xFF4F7B] as [UInt32], id: \.self) { color in
                    RoundedRectangle(cornerRadius: width * 0.04).fill(Color(hex: color)).frame(width: width * 0.165, height: width * 0.165)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.top, width * 0.04)
        .frame(width: width, height: width * 1.25)
        .background(LinearGradient(colors: [Color(hex: 0x3A1CA8), Color(hex: 0xC62A92), Color(hex: 0xFF8A4A)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing))
        .clipShape(.rect(cornerRadius: width * 0.13))
        .overlay { RoundedRectangle(cornerRadius: width * 0.13).stroke(Color(hex: 0x15131F), lineWidth: width * 0.03) }
        .accessibilityElement().accessibilityLabel("Picture of a Home Screen with your widgets")
    }
}
