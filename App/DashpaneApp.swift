import SwiftUI

@main
struct DashpaneApp: App {
    @State private var model: AppModel
    @State private var purchases: Purchases
    @Environment(\.scenePhase) private var phase

    init() {
        #if DEBUG
        Demo.prepare()
        #endif
        let model = AppModel()
        _model = State(initialValue: model)
        _purchases = State(initialValue: Purchases(model: model))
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
                }
        }
    }
}
