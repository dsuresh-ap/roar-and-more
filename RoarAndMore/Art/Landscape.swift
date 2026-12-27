import CoreGraphics
import Foundation

/// The paper-cut world, read from landscape.json. Coordinates are points with
/// y growing downward, and every motif stands on y = 0.
nonisolated struct Landscape: Decodable {
    struct Shape: Decodable {
        let tone: String
        let path: String?
        let circle: [CGFloat]?
        let rect: [CGFloat]?

        var cgPath: CGPath {
            if let path { return CGPath.fromSVG(path) }
            if let c = circle {
                return CGPath(ellipseIn: CGRect(x: c[0] - c[2], y: c[1] - c[2], width: c[2] * 2, height: c[2] * 2), transform: nil)
            }
            guard let r = rect else { return CGMutablePath() }
            let corner = min(r[4], r[2] / 2, r[3] / 2)
            return CGPath(roundedRect: CGRect(x: r[0], y: r[1], width: r[2], height: r[3]), cornerWidth: corner, cornerHeight: corner, transform: nil)
        }
    }

    struct Placement: Decodable {
        let motif: String
        let x: CGFloat
        let scale: CGFloat
        let dy: CGFloat
    }

    struct Band: Decodable {
        let id: String
        let palette: [String: String]
        /// Each wave is amplitude, cycles per period, phase.
        let far: [[CGFloat]]
        let near: [[CGFloat]]
        let motifs: [Placement]

        func color(_ tone: String) -> RGB { RGB(hex: palette[tone] ?? "#FF00FF") }
    }

    /// Every band repeats horizontally at this width, so it can fill any screen.
    let period: CGFloat
    let motifs: [String: [Shape]]
    let bands: [Band]

    static let shared: Landscape = Bundle.main.decode("landscape")

    func band(_ id: String) -> Band {
        guard let band = bands.first(where: { $0.id == id }) else { fatalError("No landscape for \(id)") }
        return band
    }

    func ridge(_ waves: [[CGFloat]], at x: CGFloat) -> CGFloat {
        waves.reduce(0) { $0 + $1[0] * sin(2 * .pi * $1[1] * x / period + $1[2]) }
    }

    /// A hill from its wavy top edge down to `bottom`, one period wide.
    func hill(_ waves: [[CGFloat]], top: CGFloat, bottom: CGFloat) -> CGPath {
        let path = CGMutablePath()
        path.move(to: CGPoint(x: 0, y: bottom))
        for x in stride(from: 0, through: period, by: 6) {
            path.addLine(to: CGPoint(x: x, y: top + ridge(waves, at: x)))
        }
        path.addLine(to: CGPoint(x: period, y: bottom))
        path.closeSubpath()
        return path
    }
}

/// An sRGB colour with the small amount of mixing the app needs.
nonisolated struct RGB: Equatable {
    var r, g, b: CGFloat

    init(r: CGFloat, g: CGFloat, b: CGFloat) {
        (self.r, self.g, self.b) = (r, g, b)
    }

    init(hex: String) {
        let value = Int(hex.dropFirst(), radix: 16) ?? 0
        self.init(r: CGFloat(value >> 16 & 255) / 255, g: CGFloat(value >> 8 & 255) / 255, b: CGFloat(value & 255) / 255)
    }

    func mixed(with other: RGB, _ amount: CGFloat) -> RGB {
        RGB(r: r + (other.r - r) * amount, g: g + (other.g - g) * amount, b: b + (other.b - b) * amount)
    }

    var luminance: CGFloat {
        func linear(_ c: CGFloat) -> CGFloat { c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4) }
        return 0.2126 * linear(r) + 0.7152 * linear(g) + 0.0722 * linear(b)
    }

    func contrast(with other: RGB) -> CGFloat {
        let (a, b) = (luminance, other.luminance)
        return (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }

    var cgColor: CGColor { CGColor(srgbRed: r, green: g, blue: b, alpha: 1) }

    static let white = RGB(r: 1, g: 1, b: 1)
    static let black = RGB(r: 0, g: 0, b: 0)
}

nonisolated extension Landscape.Band {
    var back: RGB { color("back") }
    var front: RGB { color("front") }
    /// Text on the front hill.
    var ink: RGB { color("ink") }
    /// Cards that hold a photo and its name.
    var paper: RGB { back.mixed(with: .white, 0.72) }
    /// Text on the sky and on cards: always a dark shade of the habitat.
    var deepInk: RGB { ink.luminance < 0.2 ? ink : front.mixed(with: .black, 0.5) }
}

nonisolated extension CGPath {
    /// Reads the M, L, C, Q and Z commands (absolute) used by landscape.json.
    static func fromSVG(_ text: String) -> CGPath {
        let path = CGMutablePath()
        let scanner = Scanner(string: text)
        scanner.charactersToBeSkipped = CharacterSet(charactersIn: " ,\n")
        var command: Character = "M"
        func point() -> CGPoint? {
            guard let x = scanner.scanDouble(), let y = scanner.scanDouble() else { return nil }
            return CGPoint(x: x, y: y)
        }
        while !scanner.isAtEnd {
            if let letters = scanner.scanCharacters(from: .letters), let last = letters.last { command = last }
            switch command {
            case "M":
                guard let p = point() else { return path }
                path.move(to: p)
                command = "L"
            case "L":
                guard let p = point() else { return path }
                path.addLine(to: p)
            case "Q":
                guard let c = point(), let p = point() else { return path }
                path.addQuadCurve(to: p, control: c)
            case "C":
                guard let a = point(), let b = point(), let p = point() else { return path }
                path.addCurve(to: p, control1: a, control2: b)
            case "Z":
                path.closeSubpath()
            default:
                return path
            }
        }
        return path
    }
}
