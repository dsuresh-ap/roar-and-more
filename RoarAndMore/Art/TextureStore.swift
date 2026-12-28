import CoreGraphics
import ImageIO
import SpriteKit

/// Makes and caches the textures the scenes share.
final class TextureStore {
    static let shared = TextureStore()

    /// Headroom above a band so tall trees can poke past its top edge.
    static let headroom: CGFloat = 60

    private var strips: [String: SKTexture] = [:]
    private let photos = NSCache<NSString, SKTexture>()

    private init() {
        // Decoded photos: roughly 140 MB at most, dropped sooner under pressure.
        photos.totalCostLimit = 140 << 20
    }

    // MARK: Landscape

    /// Sky, motifs and far hill of a band. One period wide, meant to be repeated.
    func backStrip(_ band: Landscape.Band, height: CGFloat, horizon: CGFloat, skyEdge: Bool, scale: CGFloat) -> SKTexture {
        let world = Landscape.shared
        return strip("\(band.id)-back-\(height)-\(horizon)-\(skyEdge)-\(scale)", height: height + Self.headroom, scale: scale) { context in
            context.translateBy(x: 0, y: Self.headroom)
            if skyEdge {
                context.fill(world.hill(band.near, top: 0, bottom: height), band.back)
            }
            for place in band.motifs {
                // Drawn three times so motifs crossing the edge line up when repeated.
                for shift in [-world.period, 0, world.period] {
                    context.saveGState()
                    context.translateBy(x: place.x + shift, y: horizon + world.ridge(band.far, at: place.x) + place.dy / 2)
                    context.scaleBy(x: place.scale, y: place.scale)
                    for shape in world.motifs[place.motif] ?? [] {
                        context.fill(shape.cgPath, band.color(shape.tone))
                    }
                    context.restoreGState()
                }
            }
            context.fill(world.hill(band.far, top: horizon, bottom: height), band.color("far"))
        }
    }

    /// A single wavy-topped hill in one colour.
    func hillStrip(_ band: Landscape.Band, height: CGFloat, scale: CGFloat) -> SKTexture {
        strip("\(band.id)-hill-\(height)-\(scale)", height: height + 16, scale: scale) { context in
            context.fill(Landscape.shared.hill(band.near, top: 16, bottom: height + 16), band.front)
        }
    }

    /// Sky with a wavy lower edge, used behind the buttons at the top.
    func canopyStrip(_ band: Landscape.Band, height: CGFloat, scale: CGFloat) -> SKTexture {
        strip("\(band.id)-canopy-\(height)-\(scale)", height: height + 12, scale: scale) { context in
            context.translateBy(x: 0, y: height + 12)
            context.scaleBy(x: 1, y: -1)
            context.fill(Landscape.shared.hill([[4, 3, 0.6]], top: 8, bottom: height + 12), band.back)
        }
    }

    private func strip(_ key: String, height: CGFloat, scale: CGFloat, draw: (CGContext) -> Void) -> SKTexture {
        if let texture = strips[key] { return texture }
        let size = CGSize(width: Landscape.shared.period, height: height)
        let texture = SKTexture(cgImage: .drawn(size, scale: scale, draw))
        strips[key] = texture
        return texture
    }

    func forgetStrips() {
        strips.removeAll()
    }

    // MARK: Photos

    /// The photo with rounded corners, if it is already decoded.
    func cachedPhoto(_ id: String, pixels: Int) -> SKTexture? {
        photos.object(forKey: "\(id)-\(pixels)" as NSString)
    }

    func photo(_ id: String, pixels: Int) async -> SKTexture? {
        if let texture = cachedPhoto(id, pixels: pixels) { return texture }
        guard let image = await Self.decode(id, pixels: pixels) else { return nil }
        let texture = SKTexture(cgImage: image)
        photos.setObject(texture, forKey: "\(id)-\(pixels)" as NSString, cost: pixels * pixels * 4)
        return texture
    }

    @concurrent
    private static func decode(_ id: String, pixels: Int) async -> CGImage? {
        guard let url = Bundle.main.url(forResource: id, withExtension: "jpg"),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                  kCGImageSourceCreateThumbnailFromImageAlways: true,
                  kCGImageSourceThumbnailMaxPixelSize: pixels,
              ] as CFDictionary)
        else { return nil }
        let side = CGFloat(pixels)
        return .drawn(CGSize(width: side, height: side), scale: 1) { context in
            let frame = CGRect(x: 0, y: 0, width: side, height: side)
            let corner = side * photoCorner
            context.addPath(CGPath(roundedRect: frame, cornerWidth: corner, cornerHeight: corner, transform: nil))
            context.clip()
            context.interpolationQuality = .high
            // The context is flipped to y-down, so flip back for the image.
            context.translateBy(x: 0, y: side)
            context.scaleBy(x: 1, y: -1)
            context.draw(image, in: frame)
        }
    }

    /// Corner radius as a share of the photo's side.
    nonisolated static let photoCorner: CGFloat = 0.14
}

extension CGImage {
    /// Draws into a transparent bitmap with y growing downward.
    nonisolated static func drawn(_ size: CGSize, scale: CGFloat, _ draw: (CGContext) -> Void) -> CGImage {
        let width = max(1, Int((size.width * scale).rounded()))
        let height = max(1, Int((size.height * scale).rounded()))
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: space,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { fatalError("Can't make a \(width) by \(height) bitmap") }
        context.translateBy(x: 0, y: CGFloat(height))
        context.scaleBy(x: scale, y: -scale)
        draw(context)
        guard let image = context.makeImage() else { fatalError("Can't finish a \(width) by \(height) bitmap") }
        return image
    }
}

private extension CGContext {
    func fill(_ path: CGPath, _ color: RGB) {
        setFillColor(color.cgColor)
        addPath(path)
        fillPath()
    }
}
