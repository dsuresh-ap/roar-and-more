import SpriteKit

/// Something that can be pressed, by touch, mouse, keyboard or VoiceOver.
final class PressTarget {
    let id: String
    let label: String
    let node: SKNode
    /// Area around the node's position, in its parent's coordinates.
    let area: CGRect
    /// Fixed targets sit above the scrolling content.
    let isFixed: Bool
    var isSelected = false
    var isEnabled = true
    var startsSound = false
    /// Spoken by VoiceOver after the label, such as "Playing sound".
    var status: String?
    let action: () -> Void

    init(id: String, label: String, node: SKNode, area: CGRect, isFixed: Bool = false, action: @escaping () -> Void) {
        (self.id, self.label, self.node, self.area, self.isFixed, self.action) = (id, label, node, area, isFixed, action)
    }

    func frame(in scene: SKScene) -> CGRect {
        guard let parent = node.parent else { return .null }
        let corner = parent.convert(CGPoint(x: node.position.x + area.minX, y: node.position.y + area.minY), to: scene)
        return CGRect(origin: corner, size: area.size)
    }
}

/// Nodes that respond visually while a finger is down.
protocol PressFeedback: SKNode {
    func setPressed(_ pressed: Bool)
}

extension CGRect {
    static func centered(_ size: CGSize) -> CGRect {
        CGRect(x: -size.width / 2, y: -size.height / 2, width: size.width, height: size.height)
    }
}
