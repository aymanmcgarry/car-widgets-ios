import SwiftUI

struct PlaceView: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        Page {
            VStack(alignment: .leading, spacing: 18) {
                Heading(text: "Where do you want it?").padding(.bottom, 4)
                choice("In my car", "Needs CarPlay and iOS 26 or later", back: 0x2F2585, to: .carGuide) {
                    CarScreen(setup: model.setup, kinds: [.photo, .clock], height: 210).padding(.top, 22)
                }
                choice("On my phone", "Shows on your Home Screen", back: 0x4A1F8F, to: .phoneGuide) {
                    PhoneScreen(setup: model.setup, width: 220).padding(.top, 22)
                }
            }
        } footer: { EmptyView() }
        .onDisappear { model.justGotPlus = false }
    }

    private func choice(_ title: LocalizedStringResource, _ detail: LocalizedStringResource, back: UInt32, to screen: Screen,
                        @ViewBuilder picture: () -> some View) -> some View {
        Button { model.path.append(screen) } label: {
            VStack(spacing: 0) {
                Color(hex: back).frame(height: 170).overlay(alignment: .top) { picture() }.clipped()
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(title).font(.sora(20, .semibold))
                        Text(detail).font(.sora(16)).foregroundStyle(Color.soft)
                    }
                    Spacer()
                    Image(systemName: "chevron.forward").font(.system(size: 16, weight: .semibold)).foregroundStyle(Color.soft)
                }
                .multilineTextAlignment(.leading).padding(18)
            }
            .background(Color.card).clipShape(.rect(cornerRadius: 30))
            .overlay { RoundedRectangle(cornerRadius: 30).stroke(Color.line, lineWidth: 1) }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore).accessibilityLabel(Text(title) + Text(verbatim: ". ") + Text(detail)).accessibilityAddTraits(.isButton)
    }
}

struct CarGuideView: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        Page {
            VStack(alignment: .leading, spacing: 0) {
                CarScreen(setup: model.setup, kinds: [.photo, .clock], height: 170)
                    .frame(maxWidth: .infinity).padding(.vertical, 8)
                Heading(text: "Put it in your car").padding(.top, 18)
                Text("Do this once, while parked.").font(.sora(17)).foregroundStyle(Color.soft).padding(.top, 7).padding(.bottom, 22)
                StepList(steps: [("Connect your phone to your car", "Cable or wireless, either works."),
                                 ("Open iPhone Settings", "Tap General, then CarPlay."),
                                 ("Tap your car, then Widgets", "Your car is listed by name."),
                                 ("Tap Add Widgets", "Find this app and pick your widget.")])
            }
        } footer: {
            VStack(spacing: 2) {
                Button("It worked") { model.worksInCar = true; model.path = [] }.buttonStyle(MainButton())
                Button("I don’t see it") { model.path.append(.notShowing) }.buttonStyle(QuietButton())
            }
        }
    }
}

struct PhoneGuideView: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        Page {
            VStack(alignment: .leading, spacing: 0) {
                PhoneScreen(setup: model.setup, width: 210).frame(maxWidth: .infinity).frame(height: 190, alignment: .top).clipped()
                Heading(text: "Put it on your phone").padding(.top, 22)
                Text("You only do this once.").font(.sora(17)).foregroundStyle(Color.soft).padding(.top, 7).padding(.bottom, 22)
                StepList(steps: [("Hold down an empty spot", "Do this on your Home Screen."),
                                 ("Tap Edit, then Add Widget", "Edit is at the top left."),
                                 ("Search for Carglance", "Then swipe to the widget you want."),
                                 ("Tap Add Widget", "Drag it where you like.")])
            }
        } footer: {
            Button("Done") { model.path = [] }.buttonStyle(MainButton())
        }
    }
}

struct NotShowingView: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        Page {
            VStack(alignment: .leading, spacing: 12) {
                Heading(text: "Not showing up?").padding(.bottom, 10)
                tip("iphone", "Check your iPhone version", "Car widgets need iOS 26 or later. Yours is iOS \(UIDevice.current.systemVersion), so you’re fine.")
                tip("car.fill", "Check your car", "It must have CarPlay. If maps and music from your phone show on the screen, it does.")
                tip("chevron.backward", "Look on the left", "Widgets have their own page. Swipe right from your first page of apps.")
                tip("arrow.clockwise", "Turn it off and on", "Unplug the phone, wait ten seconds and connect again.")
            }
        } footer: {
            Button("Done") { model.path = [] }.buttonStyle(MainButton())
        }
    }

    private func tip(_ icon: String, _ title: LocalizedStringResource, _ detail: LocalizedStringResource) -> some View {
        HStack(alignment: .top, spacing: 15) {
            Image(systemName: icon).font(.system(size: 20, weight: .semibold)).foregroundStyle(Glow.pink.color)
                .frame(width: 44, height: 44).background(Color.line, in: .rect(cornerRadius: 14))
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.sora(18, .semibold))
                Text(detail).font(.sora(16)).lineSpacing(3).foregroundStyle(Color.soft)
            }
            Spacer(minLength: 0)
        }
        .padding(17).background(Color.card, in: .rect(cornerRadius: 24)).accessibilityElement(children: .combine)
    }
}
