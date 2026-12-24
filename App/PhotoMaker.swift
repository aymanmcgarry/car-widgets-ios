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

    func render(_ draft: DraftPhoto, look: PhotoLook, side: CGFloat) -> Data? {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format)
            .jpegData(withCompressionQuality: 0.88) { drawing in
                PhotoScene.draw(draft, look: look, in: drawing.cgContext, side: side)
            }
    }
}

/// How the person wants a photo to look.
struct PhotoLook: Equatable {
    var night = true
    var glow = Glow.pink
    var zoom: CGFloat = 1
    /// How far the photo is moved, as a part of the widget's width.
    var offset = CGSize.zero

    /// Keeps the car in the picture, and a plain photo without empty edges.
    func kept(inside draft: DraftPhoto) -> PhotoLook {
        var look = self
        look.zoom = min(4, max(night && draft.cutout != nil ? 0.5 : 1, zoom))
        var limit = CGSize(width: 0.4, height: 0.4)
        if !night || draft.cutout == nil {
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
    static func draw(_ draft: DraftPhoto, look: PhotoLook, in context: CGContext, side: CGFloat) {
        UIGraphicsPushContext(context)
        defer { UIGraphicsPopContext() }
        if look.night, let car = draft.cutout {
            NightScene.draw(car, glow: look.glow, zoom: look.zoom, offset: look.offset, in: context, side: side)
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

/// The glowing backdrop from the design: a lit sky, a dark floor and light along the top of the car.
enum NightScene {
    static func draw(_ car: UIImage, glow: Glow, zoom: CGFloat, offset: CGSize, in context: CGContext, side: CGFloat) {
        backdrop(glow, in: context, side: side)
        let width = side * 0.9 * zoom
        var box = CGSize(width: width, height: width * car.size.height / car.size.width)
        let tallest = side * 0.62 * zoom
        if box.height > tallest { box = CGSize(width: box.width * tallest / box.height, height: tallest) }
        let place = CGRect(x: (side - box.width) / 2 + offset.width * side,
                           y: side * 0.76 - box.height + offset.height * side, width: box.width, height: box.height)

        context.saveGState()
        context.setShadow(offset: .zero, blur: side * 0.05, color: UIColor.black.cgColor)
        context.setFillColor(UIColor(white: 0, alpha: 0.85).cgColor)
        context.fillEllipse(in: CGRect(x: place.minX + box.width * 0.04, y: place.maxY - box.height * 0.09,
                                       width: box.width * 0.92, height: box.height * 0.12))
        context.restoreGState()

        // Light on the edges, then the car itself, slightly darkened to sit in the scene.
        context.saveGState()
        context.setShadow(offset: CGSize(width: 0, height: -side * 0.004), blur: side * 0.02, color: UIColor(glow.color).cgColor)
        car.draw(in: place)
        context.restoreGState()
        let shade = car.withTintColor(UIColor(Color(hex: 0x120A3C)), renderingMode: .alwaysOriginal)
        shade.draw(in: place, blendMode: .normal, alpha: 0.16)
    }

    static func backdrop(_ glow: Glow, in context: CGContext, side: CGFloat) {
        let space = CGColorSpaceCreateDeviceRGB()
        let floor = side * 0.64
        context.setFillColor(UIColor(Color(hex: 0x120C40)).cgColor)
        context.fill(CGRect(x: 0, y: 0, width: side, height: side))
        func light(_ color: UInt32, _ alpha: CGFloat, x: CGFloat, y: CGFloat, radius: CGFloat) {
            let base = UIColor(Color(hex: color))
            let colors = [base.withAlphaComponent(alpha).cgColor, base.withAlphaComponent(alpha * 0.45).cgColor,
                          base.withAlphaComponent(0).cgColor] as CFArray
            guard let gradient = CGGradient(colorsSpace: space, colors: colors, locations: [0, 0.5, 1]) else { return }
            context.drawRadialGradient(gradient, startCenter: CGPoint(x: side * x, y: side * y), startRadius: 0,
                                       endCenter: CGPoint(x: side * x, y: side * y), endRadius: side * radius, options: [])
        }
        light(0x6028E6, 0.9, x: 0.5, y: 0.22, radius: 0.75)
        light(glow.hex, 0.95, x: 0.25, y: 0.5, radius: 0.62)
        light(glow.partner, 0.95, x: 0.85, y: 0.56, radius: 0.5)
        // The floor: the same light, much darker.
        let dark = [UIColor(Color(hex: 0x0C0928)).withAlphaComponent(0.72).cgColor, UIColor(Color(hex: 0x0C0928)).cgColor] as CFArray
        if let gradient = CGGradient(colorsSpace: space, colors: dark, locations: [0, 1]) {
            context.saveGState()
            context.clip(to: CGRect(x: 0, y: floor, width: side, height: side - floor))
            context.drawLinearGradient(gradient, start: CGPoint(x: 0, y: floor), end: CGPoint(x: 0, y: side), options: [])
            context.restoreGState()
        }
    }
}
