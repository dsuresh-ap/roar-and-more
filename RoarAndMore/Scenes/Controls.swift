import SpriteKit
#if canImport(UIKit)
import UIKit
#else
import AppKit
#endif

extension SKColor {
    convenience init(_ rgb: RGB) {
        self.init(red: rgb.r, green: rgb.g, blue: rgb.b, alpha: 1)
    }
}

extension SKLabelNode {
    static let boldFont = "Andika-Bold"

    /// A single line of Andika that shrinks when it's too wide.
    static func line(_ text: String, size: CGFloat, color: RGB, maxWidth: CGFloat = .infinity) -> SKLabelNode {
        let label = SKLabelNode(fontNamed: boldFont)
        label.text = text
        label.fontSize = size
        label.fontColor = SKColor(color)
        if label.frame.width > maxWidth { label.fontSize = size * maxWidth / label.frame.width }
        return label
    }
}

/// A system symbol drawn in one colour, at its natural size in points.
func symbolSprite(_ name: String, size: CGFloat, color: RGB, scale: CGFloat) -> SKSpriteNode {
    #if canImport(UIKit)
    let configuration = UIImage.SymbolConfiguration(pointSize: size, weight: .bold)
    guard let image = UIImage(systemName: name, withConfiguration: configuration) else { fatalError("No symbol called \(name)") }
    let format = UIGraphicsImageRendererFormat()
    format.scale = scale
    let drawn = UIGraphicsImageRenderer(size: image.size, format: format).image { _ in
        image.withTintColor(SKColor(color), renderingMode: .alwaysOriginal).draw(at: .zero)
    }
    return SKSpriteNode(texture: SKTexture(image: drawn), size: image.size)
    #else
    let configuration = NSImage.SymbolConfiguration(pointSize: size, weight: .bold)
        .applying(.init(paletteColors: [SKColor(color)]))
    guard let image = NSImage(systemSymbolName: name, accessibilityDescription: nil)?.withSymbolConfiguration(configuration)
    else { fatalError("No symbol called \(name)") }
    var frame = CGRect(x: 0, y: 0, width: image.size.width * scale, height: image.size.height * scale)
    guard let bitmap = image.cgImage(forProposedRect: &frame, context: nil, hints: [.ctm: NSAffineTransform(transform: AffineTransform(scale: scale))])
    else { fatalError("Can't draw the symbol \(name)") }
    return SKSpriteNode(texture: SKTexture(cgImage: bitmap), size: image.size)
    #endif
}

/// A round pebble with a symbol on it.
final class PebbleButton: SKNode, PressFeedback {
    struct Look {
        let fill: RGB
        let ink: RGB
        let scale: CGFloat
    }

    init(symbol: String, diameter: CGFloat, look: Look, crossedOut: Bool = false) {
        super.init()
        let circle = SKShapeNode(circleOfRadius: diameter / 2)
        circle.fillColor = SKColor(look.fill)
        circle.strokeColor = .clear
        addChild(circle)

        let icon = symbolSprite(symbol, size: diameter * 0.4, color: look.ink, scale: look.scale)
        icon.alpha = crossedOut ? 0.45 : 1
        addChild(icon)

        if crossedOut {
            let reach = diameter * 0.24
            let path = CGMutablePath()
            path.move(to: CGPoint(x: -reach, y: reach))
            path.addLine(to: CGPoint(x: reach, y: -reach))
            let slash = SKShapeNode(path: path)
            slash.strokeColor = SKColor(look.ink)
            slash.lineWidth = diameter * 0.065
            slash.lineCap = .round
            addChild(slash)
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    func setPressed(_ pressed: Bool) {
        run(.scale(to: pressed ? 0.92 : 1, duration: 0.12), withKey: "press")
    }
}

/// Two choices side by side, with the current one filled in.
final class ChoicePill: SKNode {
    struct Choice {
        let id: String
        let label: String
        let symbol: String
        let isSelected: Bool
        let action: () -> Void
    }

    private(set) var targets: [PressTarget] = []

    static func width(segment: CGFloat) -> CGFloat { segment * 2 + 8 }

    init(_ choices: [Choice], segment: CGFloat, look: PebbleButton.Look, selectedFill: RGB, selectedInk: RGB) {
        super.init()
        let size = CGSize(width: Self.width(segment: segment), height: segment + 8)
        let capsule = SKShapeNode(rectOf: size, cornerRadius: size.height / 2)
        capsule.fillColor = SKColor(look.fill)
        capsule.strokeColor = .clear
        addChild(capsule)

        for (index, choice) in choices.enumerated() {
            let button = PebbleButton(
                symbol: choice.symbol, diameter: segment,
                look: .init(fill: choice.isSelected ? selectedFill : look.fill, ink: choice.isSelected ? selectedInk : look.ink, scale: look.scale)
            )
            button.position = CGPoint(x: (CGFloat(index) - 0.5) * segment, y: 0)
            addChild(button)
            let target = PressTarget(id: choice.id, label: choice.label, node: button,
                                     area: .centered(CGSize(width: segment, height: size.height)), isFixed: true, action: choice.action)
            target.isSelected = choice.isSelected
            targets.append(target)
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }
}
