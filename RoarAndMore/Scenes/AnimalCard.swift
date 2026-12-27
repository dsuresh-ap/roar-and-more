import SpriteKit

/// A square photo, with the animal's name under it when used as a card.
final class AnimalCard: SKNode, PressFeedback {
    let animal: Animal
    let size: CGSize

    private let body = SKNode()
    private let photo: SKSpriteNode
    private let pixels: Int
    private var ring: SKShapeNode?
    private var loading: Task<Void, Never>?
    private let ringColor: RGB
    private let cornerRadius: CGFloat

    static func labelHeight(photo side: CGFloat) -> CGFloat { max(38, side * 0.2) }

    static func size(photo side: CGFloat, inset: CGFloat) -> CGSize {
        CGSize(width: side + inset * 2, height: side + inset + labelHeight(photo: side))
    }

    /// With no `paper`, only the photo is shown.
    init(_ animal: Animal, photoSide side: CGFloat, inset: CGFloat = 0, paper: RGB?, ink: RGB, placeholder: RGB, scale: CGFloat) {
        self.animal = animal
        size = paper == nil ? CGSize(width: side, height: side) : Self.size(photo: side, inset: inset)
        cornerRadius = side * TextureStore.photoCorner + inset
        ringColor = ink
        pixels = min(1000, Int((side * scale / 100).rounded(.up)) * 100)
        photo = SKSpriteNode(color: .clear, size: CGSize(width: side, height: side))
        super.init()
        addChild(body)

        if let paper {
            let card = SKShapeNode(rectOf: size, cornerRadius: cornerRadius)
            card.fillColor = SKColor(paper)
            card.strokeColor = .clear
            body.addChild(card)

            let strip = Self.labelHeight(photo: side)
            let label = SKLabelNode.line(animal.name, size: strip * 0.56, color: ink, maxWidth: side - 8)
            label.verticalAlignmentMode = .baseline
            label.position = CGPoint(x: 0, y: -size.height / 2 + strip * 0.33)
            body.addChild(label)
        }

        let centre = CGPoint(x: 0, y: size.height / 2 - (paper == nil ? 0 : inset) - side / 2)
        let blank = SKShapeNode(rectOf: CGSize(width: side, height: side), cornerRadius: side * TextureStore.photoCorner)
        blank.fillColor = SKColor(placeholder)
        blank.strokeColor = .clear
        blank.position = centre
        body.addChild(blank)
        photo.position = centre
        body.addChild(photo)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    /// Loads the photo when the card is near the screen and lets go of it when it isn't.
    func setNearby(_ nearby: Bool) {
        guard nearby else {
            loading?.cancel()
            loading = nil
            photo.texture = nil
            return
        }
        guard photo.texture == nil, loading == nil else { return }
        if let texture = TextureStore.shared.cachedPhoto(animal.id, pixels: pixels) {
            photo.texture = texture
            return
        }
        loading = Task { [weak self, animal, pixels] in
            let texture = await TextureStore.shared.photo(animal.id, pixels: pixels)
            guard !Task.isCancelled, let self else { return }
            loading = nil
            photo.texture = texture
            photo.alpha = 0
            photo.run(.fadeIn(withDuration: 0.25), withKey: "appear")
        }
    }

    func setPressed(_ pressed: Bool) {
        body.run(.scale(to: pressed ? 0.97 : 1, duration: 0.1), withKey: "press")
    }

    /// While the animal is heard the card lifts slightly and a slow ring opens around it.
    func setHeard(_ heard: Bool, reduceMotion: Bool) {
        ring?.removeFromParent()
        ring = nil
        body.removeAction(forKey: "press")
        let lift = SKAction.scale(to: heard && !reduceMotion ? 1.03 : 1, duration: 0.35)
        lift.timingMode = .easeInEaseOut
        body.run(lift, withKey: "press")
        zPosition = heard ? 1 : 0
        guard heard else { return }

        let outline = SKShapeNode(rectOf: CGSize(width: size.width + 6, height: size.height + 6), cornerRadius: cornerRadius + 3)
        outline.fillColor = .clear
        outline.strokeColor = SKColor(ringColor)
        outline.lineWidth = max(3, size.width * 0.014)
        outline.alpha = 0.55
        addChild(outline)
        ring = outline
        if !reduceMotion {
            let open = SKAction.group([.scale(to: 1.07, duration: 1.6), .fadeOut(withDuration: 1.6)])
            open.timingMode = .easeOut
            outline.setScale(1.02)
            outline.run(.repeatForever(.sequence([open, .group([.scale(to: 1.02, duration: 0), .fadeAlpha(to: 0.55, duration: 0)])])))
        }
    }
}
