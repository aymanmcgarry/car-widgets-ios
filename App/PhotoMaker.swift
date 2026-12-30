import CoreImage.CIFilterBuiltins
import ImageIO
import SwiftUI
import Vision

/// A picked photo, before it is saved.
struct DraftPhoto: Identifiable, @unchecked Sendable {
    let id = UUID()
    let photo: UIImage
    /// The car without its background. Nil when iPhone could not find one.
    let cutout: UIImage?
    let suggestedGlow: Glow
    /// Set when it comes from a photo that is already in the app.
    var saved: String?
    var look: PhotoLook?
}

/// Turns a photo into a widget picture. All of it runs on the phone.
actor PhotoMaker {
    /// Widgets may only hold small pictures, so the app keeps a sharper copy for itself.
    static let widgetSide: CGFloat = 720
    static let appSide: CGFloat = 1200
    private let context = CIContext()

    func prepare(_ data: Data) -> DraftPhoto? {
        // Reads the photo small and the right way up, so a huge photo cannot use up the memory.
        let options: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true,
                                        kCGImageSourceCreateThumbnailWithTransform: true,
                                        kCGImageSourceThumbnailMaxPixelSize: 1400]
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        let cutout = cutOut(image)
        return DraftPhoto(photo: UIImage(cgImage: image), cutout: cutout.map { UIImage(cgImage: $0) },
                          suggestedGlow: cutout.map { suggestGlow($0) } ?? .pink)
    }

    private func cutOut(_ image: CGImage) -> CGImage? {
        let request = VNGenerateForegroundInstanceMaskRequest()
        let handler = VNImageRequestHandler(cgImage: image)
        guard (try? handler.perform([request])) != nil, let found = request.results?.first, !found.allInstances.isEmpty,
              let buffer = try? found.generateMaskedImage(ofInstances: found.allInstances, from: handler,
                                                          croppedToInstancesExtent: true) else { return nil }
        let result = CIImage(cvPixelBuffer: buffer)
        // Something tiny is not the car.
        guard result.extent.width > CGFloat(image.width) * 0.2 else { return nil }
        return context.createCGImage(result, from: result.extent)
    }

    /// Picks the glow color furthest from the paint, so the car stands out.
    private func suggestGlow(_ cutout: CGImage) -> Glow {
        let filter = CIFilter.areaAverage()
        filter.inputImage = CIImage(cgImage: cutout)
        filter.extent = CGRect(x: 0, y: 0, width: cutout.width, height: cutout.height)
        guard let output = filter.outputImage else { return .pink }
        var pixel = [UInt8](repeating: 0, count: 4)
        context.render(output, toBitmap: &pixel, rowBytes: 4, bounds: CGRect(x: 0, y: 0, width: 1, height: 1),
                       format: .RGBA8, colorSpace: CGColorSpace(name: CGColorSpace.sRGB))
        return Glow.suited(red: pixel[0], green: pixel[1], blue: pixel[2])
    }

    /// The parts of a photo, ready to save.
    func parts(of draft: DraftPhoto, look: PhotoLook) -> PhotoParts? {
        guard let photo = draft.photo.jpegData(compressionQuality: 0.88) else { return nil }
        return PhotoParts(photo: photo, cutout: draft.cutout?.pngData(), look: try? JSONEncoder().encode(look))
    }

    /// Opens a photo that is already in the app, to change how it looks.
    func open(_ name: String) -> DraftPhoto? {
        guard let parts = Store.parts(of: name), let photo = UIImage(data: parts.photo) else { return nil }
        return DraftPhoto(photo: photo, cutout: parts.cutout.flatMap(UIImage.init(data:)), suggestedGlow: .pink, saved: name,
                          look: parts.look.flatMap { try? JSONDecoder().decode(PhotoLook.self, from: $0) })
    }

    func render(_ draft: DraftPhoto, look: PhotoLook, side: CGFloat, part: DayPart = .day) -> Data? {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format)
            .jpegData(withCompressionQuality: 0.88) { drawing in
                PhotoScene.draw(draft, look: look, in: drawing.cgContext, side: side, part: part)
            }
    }
}

/// How the person wants a photo to look.
struct PhotoLook: Codable, Equatable {
    /// Nil keeps the photo's own background.
    var scene: Backdrop? = .night
    var glow = Glow.pink
    var zoom: CGFloat = 1
    /// How far the photo is moved, as a part of the widget's width.
    var offset = CGSize.zero
    /// How the car stands in the photo, when the person says so. Else its shape decides.
    var view: CarView?

    init(scene: Backdrop? = .night, glow: Glow = .pink, zoom: CGFloat = 1, offset: CGSize = .zero, view: CarView? = nil) {
        (self.scene, self.glow, self.zoom, self.offset, self.view) = (scene, glow, zoom, offset, view)
    }
    /// Reads each part by itself, so looks saved by an older version always open.
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        func read<Value: Decodable>(_ key: CodingKeys) -> Value? { try? values.decodeIfPresent(Value.self, forKey: key) }
        self.init(scene: values.contains(.scene) ? read(.scene) ?? .night : nil, glow: read(.glow) ?? .pink, zoom: read(.zoom) ?? 1, offset: read(.offset) ?? .zero, view: read(.view))
    }
    private enum CodingKeys: String, CodingKey { case scene, glow, zoom, offset, view }

    /// Keeps the car in the picture, and a plain photo without empty edges.
    func kept(inside draft: DraftPhoto) -> PhotoLook {
        var look = self
        look.zoom = min(4, max(scene != nil && draft.cutout != nil ? 0.5 : 1, zoom))
        var limit = CGSize(width: 0.3, height: 0.3)
        if scene == nil || draft.cutout == nil {
            let size = draft.photo.size, short = min(size.width, size.height)
            limit = CGSize(width: (size.width / short * look.zoom - 1) / 2, height: (size.height / short * look.zoom - 1) / 2)
        }
        look.offset.width = min(limit.width, max(-limit.width, offset.width))
        look.offset.height = min(limit.height, max(-limit.height, offset.height))
        return look
    }
}

/// Draws the widget picture. The fitting screen and the saved file both use it, so they always match.
enum PhotoScene {
    static func draw(_ draft: DraftPhoto, look: PhotoLook, in context: CGContext, side: CGFloat, part: DayPart = DayPart(at: .now)) {
        UIGraphicsPushContext(context)
        defer { UIGraphicsPopContext() }
        if let scene = look.scene, let car = draft.cutout {
            CarScene.draw(car, look: look, scene: scene, part: part, in: context, side: side)
        } else {
            let size = draft.photo.size
            let fill = side / min(size.width, size.height) * look.zoom
            draft.photo.draw(in: CGRect(x: (side - size.width * fill) / 2 + look.offset.width * side,
                                        y: (side - size.height * fill) / 2 + look.offset.height * side,
                                        width: size.width * fill, height: size.height * fill))
        }
    }
}

extension Glow {
    static func suited(red: UInt8, green: UInt8, blue: UInt8) -> Glow {
        var hue: CGFloat = 0, strength: CGFloat = 0
        UIColor(red: CGFloat(red) / 255, green: CGFloat(green) / 255, blue: CGFloat(blue) / 255, alpha: 1)
            .getHue(&hue, saturation: &strength, brightness: nil, alpha: nil)
        // White, silver, gray and black cars suit any color.
        guard strength > 0.2 else { return .pink }
        func distance(_ glow: Glow) -> CGFloat {
            var other: CGFloat = 0
            UIColor(glow.color).getHue(&other, saturation: nil, brightness: nil, alpha: nil)
            let gap = abs(other - hue)
            return min(gap, 1 - gap)
        }
        return [Glow.pink, .orange, .violet, .sky, .mint].max { distance($0) < distance($1) } ?? .pink
    }
}

/// The car in front of a scene, with light along its edge.
enum CarScene {
    static func draw(_ car: UIImage, look: PhotoLook, scene: Backdrop, part: DayPart, in context: CGContext, side: CGFloat) {
        scene.draw(glow: look.glow, part: part, view: look.view ?? CarView(width: car.size.width, height: car.size.height), in: context, side: side)
        let width = side * 0.9 * look.zoom
        var box = CGSize(width: width, height: width * car.size.height / car.size.width)
        let tallest = side * 0.62 * look.zoom
        if box.height > tallest { box = CGSize(width: box.width * tallest / box.height, height: tallest) }
        let place = CGRect(x: (side - box.width) / 2 + look.offset.width * side,
                           y: side * (scene.isPhoto ? 0.775 : 0.76) - box.height + look.offset.height * side, width: box.width, height: box.height)

        if scene.isPhoto {
            // Real light from above: a dark line where the tires stand, softer further out.
            scene.softShadow(on: CGRect(x: place.midX - box.width * 0.49, y: place.maxY - box.height * 0.13, width: box.width * 0.98, height: box.height * 0.2), strength: 0.7, blur: 0.02 * side, in: context)
            scene.softShadow(on: CGRect(x: place.midX - box.width * 0.455, y: place.maxY - box.height * 0.125, width: box.width * 0.91, height: box.height * 0.15), strength: 0.95, blur: 0.006 * side, in: context)
        } else if scene == .sky {
            // A bright road shows the shadow, so it is soft.
            scene.softShadow(under: place, in: context, side: side)
        } else {
            context.saveGState()
            context.setShadow(offset: .zero, blur: side * 0.05, color: UIColor.black.cgColor)
            context.setFillColor(UIColor(white: 0, alpha: 0.85).cgColor)
            context.fillEllipse(in: CGRect(x: place.minX + box.width * 0.04, y: place.maxY - box.height * 0.09,
                                           width: box.width * 0.92, height: box.height * 0.12))
            context.restoreGState()
        }

        // Light on the edges, then the car itself, slightly darkened to sit in the scene.
        context.saveGState()
        if !scene.isPhoto { context.setShadow(offset: CGSize(width: 0, height: -side * 0.004), blur: side * 0.02, color: UIColor(Color(hex: scene.rim(look.glow, part))).cgColor) }
        car.draw(in: place)
        context.restoreGState()
        let shade = scene.shade(part)
        car.withTintColor(UIColor(Color(hex: shade.color)), renderingMode: .alwaysOriginal).draw(in: place, blendMode: .normal, alpha: shade.strength)
    }
}
