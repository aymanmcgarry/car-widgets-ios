import PhotosUI
import StoreKit
import SwiftUI

struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(Purchases.self) private var purchases
    @Environment(\.scenePhase) private var phase
    @Environment(\.requestReview) private var requestReview
    @State private var picked: PhotosPickerItem?
    @State private var preparing = false
    @State private var photoFailed = false

    var body: some View {
        @Bindable var model = model
        NavigationStack(path: $model.path) {
            Group {
                if model.started { HomeView() } else { FirstOpenView() }
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Screen.self) { screen in
                Group {
                    switch screen {
                    case .photos: PhotosView()
                    case .edit(let kind, let style): EditView(kind: kind, setup: model.setup, style: style)
                    case .dates: DatesView()
                    case .date(let id): DateView(date: model.setup.dates.first { $0.id == id })
                    case .weather: WeatherView()
                    case .drive: DriveView()
                    case .parking: ParkingView(live: model.setup.live)
                    case .news: NewsView()
                    case .place: PlaceView()
                    case .carGuide: CarGuideView()
                    case .phoneGuide: PhoneGuideView()
                    case .notShowing: NotShowingView()
                    case .settings: SettingsView()
                    case .privacy: PrivacyView()
                    }
                }
                .environment(\.screen, screen)
            }
        }
        .onGeometryChange(for: Bool.self) { $0.safeAreaInsets.top == 0 } action: { model.buttonsAreAtTheTop = $0 }
        .overlay {
            if preparing {
                VStack(spacing: 14) {
                    ProgressView().controlSize(.large).tint(Color.ink)
                    Text("Finding your car").font(.sora(17, .semibold)).foregroundStyle(Color.ink)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.night.opacity(0.85).ignoresSafeArea())
            }
        }
        .photosPicker(isPresented: $model.picksPhoto, selection: $picked, matching: .images)
        .onChange(of: picked) { _, item in
            guard let item else { return }
            picked = nil
            Task { await open(item) }
        }
        .fullScreenCover(item: $model.draft) { FitPhotoView(draft: $0) }
        .fullScreenCover(isPresented: $model.showsPlus) { PlusView() }
        .alert("That photo could not be opened", isPresented: $photoFailed) {
            Button("OK") {}
        } message: {
            Text("Please pick a different one.")
        }
        .alert("Your iPhone is full", isPresented: $model.couldNotSave) {
            Button("OK") {}
        } message: {
            Text("Your last change could not be saved. Free up some space and try again.")
        }
        .onChange(of: phase, initial: true) { _, now in if now == .active { model.readLive(); model.readWeather(); model.loadHero(); Task { await showPlusOnce() } } }
        .onChange(of: model.path.isEmpty) { _, isHome in if isHome { Task { await showPlusOnce() } } }
        .onChange(of: model.justFinished) { Task { await askForRatingOnce() } }
        #if DEBUG
        .onAppear { if let draft = Demo.draft { model.draft = draft } }
        #endif
        .onOpenURL { url in
            guard let kind = WidgetKindID(rawValue: url.host() ?? ""), model.started else { return }
            model.open(kind)
        }
    }

    /// Without a price there is nothing to show yet, so it waits for another time.
    private func showPlusOnce() async {
        guard model.mayShowPlusOnce, await model.hasPlacedWidget() else { return }
        await purchases.refresh()
        await purchases.load()
        // First a moment to see their own widgets again.
        try? await Task.sleep(for: .seconds(1.5))
        guard model.mayShowPlusOnce, !preparing, !photoFailed, !purchases.plans.isEmpty,
              UIApplication.shared.applicationState == .active else { return }
        model.openPlus()
    }

    /// Apple decides whether its question really shows.
    private func askForRatingOnce() async {
        // First a moment to see the result.
        try? await Task.sleep(for: .seconds(2))
        guard model.mayAskForRating, !preparing, !photoFailed, UIApplication.shared.applicationState == .active else { return }
        model.askedForRating = true
        requestReview()
    }

    private func open(_ item: PhotosPickerItem) async {
        preparing = true
        defer { preparing = false }
        if let data = try? await item.loadTransferable(type: Data.self), let ready = await model.prepare(data) {
            await pickerIsGone()
            model.draft = ready
        } else {
            photoFailed = true
        }
    }
}

/// A full screen that opens while Apple's photo picker still slides away loses its room around the clock.
@MainActor
private func pickerIsGone() async {
    let window = UIApplication.shared.window
    for _ in 0..<30 where window?.rootViewController?.presentedViewController != nil {
        try? await Task.sleep(for: .milliseconds(100))
    }
}

struct FirstOpenView: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Hero(image: nil, glow: .pink).toTheSides(height: 440)
                    .overlay(alignment: .topLeading) {
                        Text("Your car, glowing on the screen")
                            .font(.sora(40, .semibold, relativeTo: .largeTitle)).tight(-1.6)
                            .minimumScaleFactor(0.7).accessibilityAddTraits(.isHeader)
                            .padding(.horizontal, 28).padding(.top, 30)
                    }
                Text("Turn one photo into a widget for the car screen and your iPhone.")
                    .font(.sora(18)).lineSpacing(4).foregroundStyle(Color.soft).padding(.horizontal, 28).padding(.top, 8)
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 4) {
                Button("Choose a photo") { model.picksPhoto = true }.buttonStyle(MainButton())
                Button("Look around first") { model.started = true }.buttonStyle(QuietButton())
            }
            .padding(.horizontal, 24).padding(.bottom, 8)
        }
        .background(Color.night.ignoresSafeArea())
        .foregroundStyle(Color.ink)
    }
}
