import SpriteKit

/// The animals of one habitat, as a scrolling grid or one big card at a time.
final class HabitatScene: StageScene {
    let habitat: Habitat
    private let band: Landscape.Band
    private var cards: [AnimalCard] = []
    private var previous: PressTarget?
    private var following: PressTarget?
    /// The animal to keep in view when the screen is rebuilt.
    private var focus = 0
    /// What the last layout was made for, and where it left the animals.
    private var placed: (layout: AnimalLayout, size: CGSize, insets: SafeInsets, offset: CGFloat)?

    private var isSingle: Bool { stage.preferences.layout == .single }
    /// A phone on its side: arrows go beside the animal to leave it more height.
    private var isShort: Bool { size.height < 500 }

    init(stage: Stage, habitat: Habitat) {
        self.habitat = habitat
        band = Landscape.shared.band(habitat.id)
        super.init(stage: stage)
    }

    override func layout() {
        updateFocus()
        let before = placed
        let offset = scroll.offset
        cards.removeAll()
        previous = nil
        following = nil
        backgroundColor = SKColor(band.back)

        let barHeight: CGFloat = 60 + 20
        let hill = isSingle && !isShort ? 104 + insets.bottom : 30 + insets.bottom
        coveredTop = insets.top + barHeight
        coveredBottom = hill
        addScenery(hill: hill)
        if isSingle { layoutSingle() } else { layoutGrid() }
        let layout = stage.preferences.layout
        // Switching between sounds and names moves nothing, so the grid stays exactly where it was.
        if !isSingle, let before, before.layout == layout, before.size == size, before.insets == insets { scroll.jump(to: offset) }
        placed = (layout, size, insets, scroll.offset)
        addBar()
    }

    // MARK: Scenery and controls

    private func addScenery(hill: CGFloat) {
        let k = artScale
        let scenery = SKNode()
        scenery.zPosition = -10
        overlay.addChild(scenery)
        scenery.move(toParent: self)
        scenery.name = "scenery"
        children.filter { $0.name == "scenery" && $0 !== scenery }.forEach { $0.removeFromParent() }

        let height: CGFloat = 236
        let horizon: CGFloat = 140
        let strip = TextureStore.shared.backStrip(band, height: height, horizon: horizon, skyEdge: false, scale: pixelScale * k)
        addStrip(strip, height: height + TextureStore.headroom, top: size.height - hill - (horizon + 14 + TextureStore.headroom) * k, z: 0, to: scenery)

        let front = TextureStore.shared.hillStrip(band, height: 118, scale: pixelScale * k)
        addStrip(front, height: 118 + 16, top: size.height - hill - 16 * k, z: 0, to: overlay)
        addBlock(band.front, top: size.height - hill + 60, height: hill, z: 0, to: overlay)
    }

    private func addBar() {
        let canopy = TextureStore.shared.canopyStrip(band, height: 40, scale: pixelScale * artScale)
        // The grid scrolls away under it. One big card stays below it, so there it goes behind, clear of the ring.
        let parent = isSingle ? childNode(withName: "scenery") ?? overlay : overlay
        let z: CGFloat = isSingle ? 1 : 0
        addBlock(band.back, top: 0, height: coveredTop - 20, z: z, to: parent)
        addStrip(canopy, height: 52, top: coveredTop - 20 - 40 * artScale + 8, z: z, to: parent)

        let side = max(16, insets.left + 8)
        let right = max(16, insets.right + 8)
        // Narrow windows get slightly smaller controls.
        let fit = min(1, (size.width - side - right) / 332)
        let y = -(insets.top + 12 + 30)
        let look = PebbleButton.Look(fill: band.paper, ink: band.deepInk, scale: pixelScale)

        let back = PebbleButton(symbol: "chevron.left", diameter: 60 * fit, look: look)
        back.position = CGPoint(x: side + 30 * fit, y: y)
        back.zPosition = 2
        overlay.addChild(back)
        var controls = [PressTarget(id: "back", label: "Back", node: back, area: .centered(CGSize(width: 60 * fit, height: 60 * fit)), isFixed: true) { [stage] in stage.goHome() }]

        let preferences = stage.preferences
        let segment = 52 * fit
        let pills = [
            [ChoicePill.Choice(id: "press-sound", label: "Hear sounds", symbol: "speaker.wave.2.fill", isSelected: preferences.pressMode == .sound) { [stage] in stage.choose(.sound) },
             .init(id: "press-name", label: "Hear names", symbol: "quote.bubble.fill", isSelected: preferences.pressMode == .name) { [stage] in stage.choose(.name) }],
            [.init(id: "layout-grid", label: "Many animals", symbol: "square.grid.2x2.fill", isSelected: !isSingle) { [weak self] in self?.choose(.grid) },
             .init(id: "layout-single", label: "One animal", symbol: "square.fill", isSelected: isSingle) { [weak self] in self?.choose(.single) }],
        ]
        let width = ChoicePill.width(segment: segment)
        for (index, choices) in pills.enumerated() {
            let pill = ChoicePill(choices, segment: segment, look: look, selectedFill: band.deepInk, selectedInk: band.paper)
            pill.position = CGPoint(x: size.width - right - width / 2 - CGFloat(1 - index) * (width + 12 * fit), y: y)
            pill.zPosition = 2
            overlay.addChild(pill)
            controls += pill.targets
        }
        targets.insert(contentsOf: controls, at: 0)
    }

    private func choose(_ layout: AnimalLayout) {
        guard stage.preferences.layout != layout else { return }
        stage.preferences.layout = layout
        stage.voice.stop()
        rebuild()
    }

    // MARK: Animals

    /// Notes which animal the child is looking at. Called while the old cards are still in place.
    private func updateFocus() {
        guard let placed else { return }
        if placed.layout == .single {
            focus = scroll.pageIndex
        } else if scroll.offset != placed.offset {
            // The animal nearest the top. Without scrolling the old one still counts,
            // so turning the device there and back doesn't creep up the grid.
            focus = cards.firstIndex { content.convert($0.position, to: self).y < -coveredTop } ?? 0
        }
    }

    private func layoutGrid() {
        axis = .vertical
        scroll.page = nil
        let narrow = size.width < 600
        let margin: CGFloat = narrow ? 20 : 32
        let gap: CGFloat = narrow ? 16 : 24
        let usable = min(1300, size.width - insets.left - insets.right - margin * 2)
        let columns = max(2, Int((usable + gap) / ((narrow ? 150 : 200) + gap)))
        let inset: CGFloat = 8
        let width = (usable - gap * CGFloat(columns - 1)) / CGFloat(columns)
        let card = AnimalCard.size(photo: width - inset * 2, inset: inset)
        let left = (size.width - usable + insets.left - insets.right) / 2

        let titleSize: CGFloat = narrow ? 38 : 50
        let title = SKLabelNode.line(habitat.name, size: titleSize, color: band.deepInk, maxWidth: usable)
        title.horizontalAlignmentMode = .left
        title.position = CGPoint(x: left, y: -(coveredTop + 10 + titleSize))
        content.addChild(title)
        let top = coveredTop + 10 + titleSize * 1.55

        for (index, animal) in habitat.animals.enumerated() {
            let column = CGFloat(index % columns), row = CGFloat(index / columns)
            add(animal, photo: width - inset * 2, inset: inset,
                at: CGPoint(x: left + column * (width + gap) + width / 2, y: -(top + row * (card.height + gap) + card.height / 2)))
        }
        let rows = CGFloat((habitat.animals.count + columns - 1) / columns)
        let end = top + rows * (card.height + gap) + coveredBottom + 20
        scroll.limit = max(0, end - size.height)
        let focusRow = CGFloat(focus / columns)
        scroll.jump(to: focusRow == 0 ? 0 : focusRow * (card.height + gap) + top - coveredTop - 16)
    }

    private func layoutSingle() {
        axis = .horizontal
        let inset: CGFloat = 12
        let room = size.height - coveredTop - coveredBottom - 28
        // Solve for a photo whose card, label included, fits the space.
        let byHeight = min((room - inset) / 1.2, room - inset - 38)
        let side = min(size.width * 0.8 - inset * 2, byHeight, 700)
        let card = AnimalCard.size(photo: side, inset: inset)
        let page = card.width + 28
        for (index, animal) in habitat.animals.enumerated() {
            add(animal, photo: side, inset: inset, at: CGPoint(x: size.width / 2 + CGFloat(index) * page, y: -(coveredTop + 10 + room / 2)))
        }
        scroll.page = page
        scroll.limit = page * CGFloat(habitat.animals.count - 1)
        scroll.jump(to: page * CGFloat(min(focus, habitat.animals.count - 1)))
        addArrows()
    }

    private func addArrows() {
        let y = isShort ? -(coveredTop + size.height - coveredBottom) / 2 : -(size.height - insets.bottom - 48)
        let look = PebbleButton.Look(fill: isShort ? band.paper : band.back, ink: band.deepInk, scale: pixelScale)
        func arrow(_ symbol: String, id: String, label: String, x: CGFloat, step: Int) -> PressTarget {
            let button = PebbleButton(symbol: symbol, diameter: 72, look: look)
            button.position = CGPoint(x: x, y: y)
            button.zPosition = 3
            overlay.addChild(button)
            return PressTarget(id: id, label: label, node: button, area: .centered(CGSize(width: 72, height: 72)), isFixed: true) { [weak self] in
                self?.stage.voice.stop()
                self?.turnPage(by: step)
            }
        }
        let left = arrow("arrow.left", id: "previous", label: "Previous animal", x: max(20, insets.left + 8) + 36, step: -1)
        let right = arrow("arrow.right", id: "next", label: "Next animal", x: size.width - max(20, insets.right + 8) - 36, step: 1)
        targets += [left, right]
        (previous, following) = (left, right)
        guard !isShort else { return }

        let name = SKLabelNode.line(habitat.name, size: 28, color: band.ink, maxWidth: size.width - insets.left - insets.right - 232)
        name.verticalAlignmentMode = .center
        // Between the arrows, which a camera on one side can push over.
        name.position = CGPoint(x: (left.node.position.x + right.node.position.x) / 2, y: y)
        name.zPosition = 3
        overlay.addChild(name)
    }

    private func add(_ animal: Animal, photo side: CGFloat, inset: CGFloat, at position: CGPoint) {
        let card = AnimalCard(animal, photoSide: side, inset: inset, paper: band.paper, ink: band.deepInk, placeholder: band.color("far"), scale: pixelScale)
        card.position = position
        content.addChild(card)
        cards.append(card)
        let target = PressTarget(id: "animal-\(animal.id)", label: animal.name, node: card, area: .centered(card.size)) { [weak self] in self?.press(card) }
        target.startsSound = true
        targets.append(target)
    }

    private func press(_ card: AnimalCard) {
        // Pressing a neighbour that peeks in from the side brings it to the middle.
        if isSingle, let index = cards.firstIndex(of: card), index != scroll.pageIndex {
            stage.voice.stop()
            turnPage(by: index - scroll.pageIndex)
            return
        }
        stage.press(card.animal)
    }

    // MARK: Updates

    override func contentMoved() {
        let nearby = visibleRect.insetBy(dx: -size.width * 0.6, dy: -size.height * 0.6)
        for card in cards {
            card.setNearby(nearby.contains(content.convert(card.position, to: self)))
        }
        let index = scroll.pageIndex
        for (arrow, isOn) in [(previous, index > 0), (following, index < cards.count - 1)] {
            arrow?.isEnabled = isOn
            arrow?.node.alpha = isOn ? 1 : 0.35
        }
    }

    override func activityChanged() {
        for card in cards {
            let id = card.animal.id
            let status: String? = switch stage.voice.activity {
            case .sound(id): "Playing sound"
            case .name(id): "Saying name"
            default: nil
            }
            guard let target = targets.first(where: { $0.node === card }) else { continue }
            if target.status != status {
                target.status = status
                card.setHeard(status != nil, reduceMotion: stage.reduceMotion)
            }
        }
    }

    override func handle(_ key: Key) {
        switch key {
        case .back: stage.goHome()
        case .left: turnPage(by: -1)
        case .right: turnPage(by: 1)
        case .up where !isSingle: scrollScreen(by: -0.6)
        case .down where !isSingle: scrollScreen(by: 0.6)
        case .press where isSingle: press(cards[scroll.pageIndex])
        default: break
        }
    }
}
