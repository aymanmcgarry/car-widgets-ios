import AppIntents

/// Puts both actions under the app's name in Apple's Shortcuts app, where people pick what an automation does.
/// Siri knows them too.
struct CarglanceShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: StartDrive(), phrases: ["Start drive in \(.applicationName)"], shortTitle: "Start drive", systemImageName: "steeringwheel")
        AppShortcut(intent: StopDrive(), phrases: ["Stop drive in \(.applicationName)"], shortTitle: "Stop drive", systemImageName: "stop.fill")
    }
}
