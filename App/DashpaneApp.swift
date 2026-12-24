import SwiftUI

@main
struct DashpaneApp: App {
    @State private var model: AppModel
    @State private var purchases: Purchases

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
                .task { await purchases.watch() }
        }
    }
}
