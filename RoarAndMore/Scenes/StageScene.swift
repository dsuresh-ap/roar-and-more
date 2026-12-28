import SpriteKit
#if canImport(UIKit)
import UIKit
#else
import AppKit
#endif

/// Shared behaviour of both screens: scrolling, pressing, and keyboard control.
/// The origin is the top left corner, so content runs down into negative y.
class StageScene: SKScene {
    enum Axis { case vertical, horizontal }
    enum Key { case left, right, up, down, press, back }

    let stage: Stage
    /// Moves as the child scrolls.
    let content = SKNode()
    /// Stays put above the content.
    let overlay = SKNode()
    var scroll = ScrollModel()
    var axis = Axis.vertical
    var targets: [PressTarget] = []
    /// Scrolling content above this depth is hidden by the top bar.
    var coveredTop: CGFloat = 0
    /// Scrolling content below this distance from the bottom is hidden by a hill.
    var coveredBottom: CGFloat = 0

    private struct Press {
        let start: CGPoint
        var last: CGPoint
        var time: TimeInterval
        var target: PressTarget?
        var isDrag = false
    }

    private var presses: [ObjectIdentifier: Press] = [:]
    private var scrollingPress: ObjectIdentifier?
    private var dragVelocity: CGFloat = 0
    private var lastUpdate: TimeInterval = 0
    private var laidOutFor: (CGSize, SafeInsets)?
    private var wheelTravel: CGFloat = 0
    private var isAnnounced = false
    private var wheelRest: TimeInterval = 0

    /// How far a finger can wander and still count as a press. Small hands wobble.
    private let slop: CGFloat = 14

    init(stage: Stage) {
        self.stage = stage
        super.init(size: CGSize(width: 1, height: 1))
        anchorPoint = CGPoint(x: 0, y: 1)
        scaleMode = .resizeFill
        overlay.zPosition = 1000
        addChild(content)
        addChild(overlay)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    // MARK: For subclasses

    /// Builds everything for the current size.
    func layout() {}
    /// Called after the content has moved.
    func contentMoved() {}
    func activityChanged() {}
    func handle(_ key: Key) {}

    // MARK: Layout

    var insets: SafeInsets { stage.insets }
    var pixelScale: CGFloat { stage.pixelScale }
    /// Landscape art grows on larger screens. Each step keeps strips on whole pixels.
    var artScale: CGFloat { size.width < 600 ? 1 : size.width < 1000 ? 1.3 : 1.5 }
    var visibleRect: CGRect { CGRect(x: 0, y: -size.height, width: size.width, height: size.height) }

    override func didMove(to view: SKView) { layoutIfNeeded() }
    override func didChangeSize(_ oldSize: CGSize) { layoutIfNeeded() }

    func layoutIfNeeded() {
        guard view != nil, size.width > 100, size.height > 100 else { return }
        if let laidOutFor, laidOutFor == (size, insets) { return }
        rebuild()
    }

    func rebuild() {
        laidOutFor = (size, insets)
        presses.removeAll()
        scrollingPress = nil
        content.removeAllChildren()
        overlay.removeAllChildren()
        targets.removeAll()
        layout()
        placeContent()
        activityChanged()
        stage.targetsChanged()
    }

    /// Fills the width with copies of a repeating strip whose top left is at `origin`.
    func addStrip(_ texture: SKTexture, height: CGFloat, top: CGFloat, z: CGFloat, to parent: SKNode) {
        let width = Landscape.shared.period * artScale
        for index in 0...Int(size.width / width) {
            let sprite = SKSpriteNode(texture: texture, size: CGSize(width: width, height: height * artScale))
            sprite.anchorPoint = CGPoint(x: 0, y: 1)
            sprite.position = CGPoint(x: CGFloat(index) * width, y: -top)
            sprite.zPosition = z
            parent.addChild(sprite)
        }
    }

    func addBlock(_ color: RGB, top: CGFloat, height: CGFloat, z: CGFloat, to parent: SKNode) {
        let block = SKSpriteNode(color: SKColor(color), size: CGSize(width: size.width, height: height))
        block.anchorPoint = CGPoint(x: 0, y: 1)
        block.position = CGPoint(x: 0, y: -top)
        block.zPosition = z
        parent.addChild(block)
    }

    private func placeContent() {
        content.position = axis == .vertical ? CGPoint(x: 0, y: scroll.offset) : CGPoint(x: -scroll.offset, y: 0)
        contentMoved()
    }

    override func update(_ currentTime: TimeInterval) {
        let elapsed = min(max(currentTime - lastUpdate, 0), 1.0 / 20)
        lastUpdate = currentTime
        if !isAnnounced, view?.scene === self {
            isAnnounced = true
            stage.targetsChanged(newScreen: true)
        }
        guard scroll.isMoving else { return }
        scroll.step(CGFloat(elapsed))
        placeContent()
        if !scroll.isMoving { stage.targetsChanged() }
    }

    // MARK: Pressing

    /// Targets a child could press right now, for VoiceOver and tests.
    var visibleTargets: [PressTarget] {
        let open = CGRect(x: 0, y: -size.height + coveredBottom, width: size.width, height: size.height - coveredTop - coveredBottom)
        return targets.filter { target in
            let frame = target.frame(in: self)
            return target.isFixed || frame.intersection(open).height > min(44, frame.height / 2) && frame.intersection(open).width > 44
        }
    }

    func target(at point: CGPoint) -> PressTarget? {
        if let fixed = targets.first(where: { $0.isFixed && $0.isEnabled && $0.frame(in: self).insetBy(dx: -4, dy: -4).contains(point) }) {
            return fixed
        }
        guard point.y < -coveredTop, point.y > -size.height + coveredBottom else { return nil }
        return targets.first { !$0.isFixed && $0.isEnabled && $0.frame(in: self).contains(point) }
    }

    func pressBegan(_ id: ObjectIdentifier, at point: CGPoint, time: TimeInterval) {
        guard isCurrent else { return }
        // A finger landing on fast content stops it instead of pressing something.
        // While it's only settling, the press counts.
        let wasMoving = scroll.isMoving && !scroll.isDragging && axis == .vertical && scroll.speed > 150
        let target = wasMoving ? nil : target(at: point)
        presses[id] = Press(start: point, last: point, time: time, target: target)
        (target?.node as? PressFeedback)?.setPressed(true)
        if wasMoving { scroll.jump(to: scroll.offset) }
    }

    func pressMoved(_ id: ObjectIdentifier, to point: CGPoint, time: TimeInterval) {
        guard var press = presses[id] else { return }
        let travel = hypot(point.x - press.start.x, point.y - press.start.y)
        if !press.isDrag, travel > slop {
            press.isDrag = true
            (press.target?.node as? PressFeedback)?.setPressed(false)
            press.target = nil
            if scrollingPress == nil {
                scrollingPress = id
                scroll.beginDrag()
                dragVelocity = 0
            }
        }
        if scrollingPress == id {
            let delta = axis == .vertical ? point.y - press.last.y : press.last.x - point.x
            scroll.drag(by: delta)
            let elapsed = max(time - press.time, 0.001)
            dragVelocity = dragVelocity * 0.4 + delta / CGFloat(elapsed) * 0.6
            placeContent()
        }
        press.last = point
        press.time = time
        presses[id] = press
    }

    func pressEnded(_ id: ObjectIdentifier, time: TimeInterval, cancelled: Bool = false) {
        guard let press = presses.removeValue(forKey: id) else { return }
        if scrollingPress == id {
            scrollingPress = nil
            // A finger that rested before lifting shouldn't fling the page.
            scroll.endDrag(velocity: cancelled || time - press.time > 0.1 ? 0 : dragVelocity)
        }
        guard let target = press.target else { return }
        (target.node as? PressFeedback)?.setPressed(false)
        if !cancelled, isCurrent { target.action() }
    }

    /// False while this screen fades out, so a double press can't act twice.
    private var isCurrent: Bool { stage.scene === self }

    func turnPage(by step: Int) {
        guard let page = scroll.page else { return }
        scroll.glide(to: CGFloat(scroll.pageIndex + step) * page)
    }

    /// Moves most of a screen, for VoiceOver's scroll gesture and the keyboard.
    func scrollScreen(by direction: CGFloat) {
        scroll.glide(to: scroll.offset + direction * (size.height - coveredTop - coveredBottom) * 0.7)
    }

    func wheel(dx: CGFloat, dy: CGFloat, time: TimeInterval) {
        guard axis == .horizontal else {
            scroll.wheel(by: -dy)
            placeContent()
            stage.targetsChanged()
            return
        }
        // One page per flick, however long the flick is.
        guard time > wheelRest else { return }
        wheelTravel += abs(dx) > abs(dy) ? -dx : -dy
        if abs(wheelTravel) > 24 {
            turnPage(by: wheelTravel > 0 ? 1 : -1)
            wheelTravel = 0
            wheelRest = time + 0.6
        }
    }

    // MARK: Events

    #if canImport(UIKit)
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches { pressBegan(ObjectIdentifier(touch), at: touch.location(in: self), time: touch.timestamp) }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches { pressMoved(ObjectIdentifier(touch), to: touch.location(in: self), time: touch.timestamp) }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches { pressEnded(ObjectIdentifier(touch), time: touch.timestamp) }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches { pressEnded(ObjectIdentifier(touch), time: touch.timestamp, cancelled: true) }
    }
    #else
    override func mouseDown(with event: NSEvent) {
        pressBegan(ObjectIdentifier(self), at: event.location(in: self), time: event.timestamp)
    }

    override func mouseDragged(with event: NSEvent) {
        pressMoved(ObjectIdentifier(self), to: event.location(in: self), time: event.timestamp)
    }

    override func mouseUp(with event: NSEvent) {
        pressEnded(ObjectIdentifier(self), time: event.timestamp)
    }

    override func scrollWheel(with event: NSEvent) {
        let step: CGFloat = event.hasPreciseScrollingDeltas ? 1 : 12
        wheel(dx: event.scrollingDeltaX * step, dy: event.scrollingDeltaY * step, time: event.timestamp)
    }

    override func keyDown(with event: NSEvent) {
        let keys: [UInt16: Key] = [123: .left, 124: .right, 125: .down, 126: .up, 49: .press, 36: .press, 53: .back]
        guard isCurrent, let key = keys[event.keyCode] else { return super.keyDown(with: event) }
        handle(key)
    }
    #endif
}
