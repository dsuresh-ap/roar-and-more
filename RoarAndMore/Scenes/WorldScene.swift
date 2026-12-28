import SpriteKit

/// The home screen: one landscape from the icy peaks down to the ocean floor.
/// Each layer is a habitat.
final class WorldScene: StageScene {
    private static let bandHeight: CGFloat = 236
    private static let horizon: CGFloat = 140
    private static let hillTop: CGFloat = 158

    private var covers: [AnimalCard] = []

    /// Remembered so coming back from a habitat returns to the same place.
    init(stage: Stage, offset: CGFloat) {
        super.init(stage: stage)
        scroll.limit = .greatestFiniteMagnitude
        scroll.jump(to: offset)
    }

    override func layout() {
        let k = artScale
        let habitats = Catalog.shared.habitats
        let bandHeight = Self.bandHeight * k
        let left = max(24, insets.left + 12)
        let titleSize: CGFloat = size.width < 600 ? 34 : 46
        let sky = insets.top + 40 + titleSize
        let sceneryScale = pixelScale * k
        let ice = Landscape.shared.band(habitats[0].id)
        backgroundColor = SKColor(ice.back)
        covers.removeAll()

        let title = SKLabelNode.line("Roar and More", size: titleSize, color: ice.deepInk, maxWidth: size.width - left - 110 - insets.right)
        title.horizontalAlignmentMode = .left
        title.position = CGPoint(x: left, y: -(insets.top + 16 + titleSize))
        content.addChild(title)

        for (index, habitat) in habitats.enumerated() {
            let band = Landscape.shared.band(habitat.id)
            let top = sky + CGFloat(index) * bandHeight
            let z = CGFloat(index) * 10

            let back = TextureStore.shared.backStrip(band, height: Self.bandHeight, horizon: Self.horizon, skyEdge: index > 0, scale: sceneryScale)
            addStrip(back, height: Self.bandHeight + TextureStore.headroom, top: top - TextureStore.headroom * k, z: z, to: content)
            addCovers(habitat, band: band, top: top, onRight: index.isMultiple(of: 2), z: z + 3)

            let hillHeight = Self.bandHeight - Self.hillTop + 40
            addStrip(TextureStore.shared.hillStrip(band, height: hillHeight, scale: sceneryScale), height: hillHeight + 16, top: top + (Self.hillTop - 16) * k, z: z + 5, to: content)

            let name = SKLabelNode.line(habitat.name, size: 30 * k, color: band.ink, maxWidth: size.width - left * 2)
            name.horizontalAlignmentMode = .left
            name.position = CGPoint(x: left, y: -(top + 212 * k))
            name.zPosition = z + 6
            content.addChild(name)

            let spot = SKNode()
            spot.position = CGPoint(x: size.width / 2, y: -(top + bandHeight / 2 + 12 * k))
            content.addChild(spot)
            targets.append(PressTarget(id: "habitat-\(habitat.id)", label: habitat.name, node: spot,
                                       area: .centered(CGSize(width: size.width, height: bandHeight))) { [stage] in stage.open(habitat) })
        }

        let floor = Landscape.shared.band(habitats[habitats.count - 1].id)
        let bottom = sky + CGFloat(habitats.count) * bandHeight
        addBlock(floor.front, top: bottom + 12, height: size.height + 200, z: 200, to: content)
        addAbout(on: floor, top: bottom + 44)

        scroll.limit = max(0, bottom + 130 + insets.bottom - size.height)
        scroll.jump(to: scroll.offset)
        addMusicButton(ice)
    }

    private func addCovers(_ habitat: Habitat, band: Landscape.Band, top: CGFloat, onRight: Bool, z: CGFloat) {
        let k = artScale
        let side = 104 * k
        let step = side + 12 * k
        let count = size.width < 500 ? 2 : size.width < 800 ? 3 : 5
        let animals = Array(habitat.coverAnimals.prefix(count))
        let margin = max(24, (onRight ? insets.right : insets.left) + 12)
        let first = onRight ? size.width - margin - step * CGFloat(animals.count) + 12 * k : margin
        for (index, animal) in animals.enumerated() {
            let card = AnimalCard(animal, photoSide: side, paper: nil, ink: band.deepInk, placeholder: band.color("far"), scale: pixelScale)
            card.position = CGPoint(x: first + CGFloat(index) * step + side / 2, y: -(top + 114 * k))
            card.zRotation = index.isMultiple(of: 2) ? 0.03 : -0.03
            card.zPosition = z
            content.addChild(card)
            covers.append(card)
        }
    }

    private func addAbout(on band: Landscape.Band, top: CGFloat) {
        let label = SKLabelNode.line("For grown-ups", size: 20, color: band.ink)
        label.verticalAlignmentMode = .center
        label.position = CGPoint(x: size.width / 2, y: -(top + 12))
        label.zPosition = 201
        content.addChild(label)
        targets.append(PressTarget(id: "about", label: "For grown-ups", node: label,
                                   area: .centered(CGSize(width: label.frame.width + 48, height: 48))) { [stage] in stage.showAbout() })
    }

    private func addMusicButton(_ band: Landscape.Band) {
        let on = stage.preferences.musicOn
        let button = PebbleButton(symbol: "music.note", diameter: 60, look: .init(fill: band.paper, ink: band.deepInk, scale: pixelScale), crossedOut: !on)
        button.position = CGPoint(x: size.width - insets.right - 20 - 30, y: -(insets.top + 12 + 30))
        overlay.addChild(button)
        let target = PressTarget(id: "music", label: "Music", node: button, area: .centered(CGSize(width: 60, height: 60)), isFixed: true) { [stage] in stage.toggleMusic() }
        target.status = on ? "On" : "Off"
        targets.insert(target, at: 0)
    }

    override func contentMoved() {
        for card in covers {
            let y = content.convert(card.position, to: self).y
            card.setNearby(y < 300 && y > -size.height - 300)
        }
    }

    override func handle(_ key: Key) {
        switch key {
        case .up: scrollScreen(by: -0.6)
        case .down: scrollScreen(by: 0.6)
        default: break
        }
    }
}
