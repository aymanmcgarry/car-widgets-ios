import BackgroundTasks
import SwiftUI

@main
struct CarglanceApp: App {
    @State private var model: AppModel
    @State private var purchases: Purchases
    @Environment(\.scenePhase) private var phase

    init() {
        #if DEBUG
        Demo.prepare()
        let model = AppModel(), purchases = Demo.purchases(model)
        #else
        let model = AppModel(), purchases = Purchases(model: model)
        #endif
        _model = State(initialValue: model)
        _purchases = State(initialValue: purchases)
    }

    private static let checkID = "com.carglance.app.plus-check"

    private static func askForACheck() {
        let request = BGAppRefreshTaskRequest(identifier: checkID)
        request.earliestBeginDate = .now.addingTimeInterval(86400)
        try? BGTaskScheduler.shared.submit(request)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model).environment(purchases)
                .preferredColorScheme(.dark)
                .tint(Glow.pink.color)
                // Larger than this, long words no longer fit beside the widgets.
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                .task { await purchases.watch() }
                .onChange(of: phase) { _, now in
                    // A refund can come through while the app is in the background.
                    if now == .active { Task { await purchases.refresh() } }
                    if now == .background { Self.askForACheck() }
                }
        }
        // Many people set their widgets once and rarely open the app. This keeps Plus right in the meantime.
        .backgroundTask(.appRefresh(Self.checkID)) {
            await Self.askForACheck()
            await purchases.refresh()
        }
    }
}
