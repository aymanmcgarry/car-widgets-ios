import SwiftUI

/// The Weather widget: the person's car in the weather outside. It asks for the place only here, after a tap.
struct WeatherView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var phase

    private var setup: Setup { model.setup }

    var body: some View {
        Page(title: WidgetKindID.weather.title) {
            VStack(alignment: .leading, spacing: 26) {
                TimelineView(.everyMinute) { _ in
                    WidgetFace(kind: .weather, setup: setup).frame(width: 230, height: 230)
                        .clipShape(.rect(cornerRadius: 52, style: .continuous))
                }
                .shadow(color: Glow.sky.color.opacity(0.35), radius: 34)
                .frame(maxWidth: .infinity).padding(.vertical, 26)
                VStack(alignment: .leading, spacing: 10) {
                    Text("Your car in the weather outside: how warm it is and what changes next. When it rains or snows, it does so on your widget too.")
                    status.foregroundStyle(Color.soft)
                }
                .font(.sora(17)).lineSpacing(4)
                if setup.weather == nil, !model.placeIsOff {
                    Button(model.checksWeather ? "Checking the weather" : "Show my weather") { Task { await model.checkWeather(asks: true) } }
                        .buttonStyle(MainButton(fill: Color.chip, text: .ink)).disabled(model.checksWeather)
                } else if model.placeIsOff {
                    Button("Open iPhone Settings") { if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) } }
                        .buttonStyle(MainButton(fill: Color.chip, text: .ink))
                }
                VStack(alignment: .leading, spacing: 0) {
                    Text(verbatim: "\u{F8FF} Weather").font(.system(size: 17, weight: .semibold))
                    Link("Where this weather comes from", destination: WeatherCheck.sources).font(.sora(15, .semibold)).foregroundStyle(Glow.pink.color)
                        .multilineTextAlignment(.leading).frame(minHeight: 44)
                }
            }
        } footer: {
            VStack(spacing: 12) {
                if setup.hasPlus {
                    Button("Add to my car or phone") { model.path.append(.place) }.buttonStyle(MainButton()).disabled(setup.weather == nil)
                } else {
                    Text("Try it as long as you like. Plus lets you add it to your car or phone.")
                        .font(.sora(15)).foregroundStyle(Color.soft).multilineTextAlignment(.center)
                    Button("Add it with Plus") { model.openPlus(for: .weather) }.buttonStyle(MainButton(fill: Glow.pink.color))
                }
            }
        }
        .task { await model.checkWeather() }
        .onChange(of: phase) { _, now in if now == .active { Task { await model.checkWeather() } } }
    }

    private var status: Text {
        if model.placeIsOff { return Text("Location is off for Carglance. Turn it on in iPhone Settings to see your weather.") }
        if model.weatherFailed { return Text("Apple Weather gave no answer. Please try again later.") }
        guard let weather = setup.weather else { return Text("This is an example. For your own weather, iPhone asks if Carglance may use your location.") }
        return Text("Checked at \(weather.checked.formatted(date: .omitted, time: .shortened)). It is checked again every 3 hours.")
    }
}
