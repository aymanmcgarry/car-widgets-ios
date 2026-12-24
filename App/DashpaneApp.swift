import SwiftUI
import WidgetKit

@main
struct DashpaneApp: App {
    init() {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-demo") { Demo.savePhoto() }
        #endif
    }
    var body: some Scene {
        WindowGroup {
            if let image = UIImage(contentsOfFile: Store.photoURL("main").path) {
                Image(uiImage: image).resizable().scaledToFit().accessibilityIdentifier("photo")
            } else {
                Text("No photo")
            }
        }
    }
}

#if DEBUG
/// A test picture with a colored frame, so a screenshot shows if any edge gets cut off.
enum Demo {
    static func savePhoto() {
        let size = CGSize(width: 600, height: 600)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let image = UIGraphicsImageRenderer(size: size, format: format).image { context in
            let colors = [UIColor.systemPurple.cgColor, UIColor.systemOrange.cgColor] as CFArray
            let gradient = CGGradient(colorsSpace: nil, colors: colors, locations: nil)!
            context.cgContext.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: 600), options: [])
            UIColor.green.setStroke()
            let frame = UIBezierPath(rect: CGRect(x: 10, y: 10, width: 580, height: 580))
            frame.lineWidth = 20
            frame.stroke()
            let symbol = UIImage(systemName: "car.side.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 220))
            symbol?.withTintColor(.white, renderingMode: .alwaysOriginal).draw(in: CGRect(x: 100, y: 200, width: 400, height: 220))
        }
        try? image.jpegData(compressionQuality: 0.9)?.write(to: Store.photoURL("main"))
        WidgetCenter.shared.reloadAllTimelines()
    }
}
#endif
