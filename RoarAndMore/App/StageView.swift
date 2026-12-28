import SpriteKit
import SwiftUI

/// The SpriteKit view, which also describes what's on screen to VoiceOver and
/// to the end-to-end tests.
final class StageView: SKView {
    weak var stage: Stage?
    private var elements: [String: StageElement] = [:]

    /// Nothing while two screens cross-fade, because neither can be pressed.
    private var stageScene: StageScene? {
        guard let scene = stage?.scene, scene === self.scene else { return nil }
        return scene
    }

    /// Reuses elements between calls so VoiceOver keeps its place.
    private func currentElements() -> [StageElement] {
        guard let scene = stageScene else { return [] }
        let targets = scene.visibleTargets
        let ids = Set(targets.map(\.id))
        elements = elements.filter { ids.contains($0.key) }
        return targets.map { target in
            let element = elements[target.id] ?? StageElement(container: self)
            elements[target.id] = element
            let frame = target.frame(in: scene)
            element.show(target, frame: CGRect(x: frame.minX, y: -frame.maxY, width: frame.width, height: frame.height), viewHeight: bounds.height)
            return element
        }
    }

    #if canImport(UIKit)
    override init(frame: CGRect) {
        super.init(frame: frame)
        isMultipleTouchEnabled = true
        ignoresSiblingOrder = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func safeAreaInsetsDidChange() {
        super.safeAreaInsetsDidChange()
        stageScene?.layoutIfNeeded()
    }

    override var isAccessibilityElement: Bool {
        get { false }
        set {}
    }

    override var accessibilityElements: [Any]? {
        get { currentElements() }
        set {}
    }

    override func accessibilityElementCount() -> Int { currentElements().count }
    override func accessibilityElement(at index: Int) -> Any? {
        let all = currentElements()
        return all.indices.contains(index) ? all[index] : nil
    }

    override func index(ofAccessibilityElement element: Any) -> Int {
        currentElements().firstIndex { $0 === element as AnyObject } ?? NSNotFound
    }

    override func accessibilityScroll(_ direction: UIAccessibilityScrollDirection) -> Bool {
        guard let scene = stageScene else { return false }
        switch (scene.axis, direction) {
        case (.vertical, .up): scene.scrollScreen(by: -1)
        case (.vertical, .down): scene.scrollScreen(by: 1)
        case (.horizontal, .left): scene.turnPage(by: 1)
        case (.horizontal, .right): scene.turnPage(by: -1)
        default: return false
        }
        return true
    }

    // Keyboards on iPad
    override var canBecomeFirstResponder: Bool { true }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil { becomeFirstResponder() }
    }

    override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        let keys: [UIKeyboardHIDUsage: StageScene.Key] = [
            .keyboardLeftArrow: .left, .keyboardRightArrow: .right, .keyboardUpArrow: .up, .keyboardDownArrow: .down,
            .keyboardSpacebar: .press, .keyboardReturnOrEnter: .press, .keyboardEscape: .back,
        ]
        let pressed = presses.compactMap { $0.key.flatMap { keys[$0.keyCode] } }
        if pressed.isEmpty { return super.pressesBegan(presses, with: event) }
        pressed.forEach { stageScene?.handle($0) }
    }
    #else
    override init(frame: CGRect) {
        super.init(frame: frame)
        ignoresSiblingOrder = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func layout() {
        super.layout()
        stageScene?.layoutIfNeeded()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        window?.makeFirstResponder(self)
    }

    /// The click that brings the window forward also presses what's under it.
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    /// SpriteKit passes clicks on to the scene, but not scrolling.
    override func scrollWheel(with event: NSEvent) { stageScene?.scrollWheel(with: event) }

    override func isAccessibilityElement() -> Bool { true }
    override func accessibilityRole() -> NSAccessibility.Role? { .group }
    override func accessibilityChildren() -> [Any]? { currentElements() }
    nonisolated override func accessibilityHitTest(_ point: NSPoint) -> Any? {
        // AppKit only asks on the main thread.
        nonisolated(unsafe) var hit: Any?
        MainActor.assumeIsolated {
            hit = currentElements().last { $0.accessibilityFrame().contains(point) } ?? self
        }
        return hit
    }
    #endif
}

#if canImport(UIKit)
final class StageElement: UIAccessibilityElement {
    private var action: (() -> Void)?

    init(container: StageView) {
        super.init(accessibilityContainer: container)
    }

    func show(_ target: PressTarget, frame: CGRect, viewHeight: CGFloat) {
        accessibilityIdentifier = target.id
        accessibilityLabel = target.label
        accessibilityValue = target.status
        accessibilityFrameInContainerSpace = frame
        accessibilityTraits = .button
        // Keeps VoiceOver from talking over the animal.
        if target.startsSound { accessibilityTraits.insert(.startsMediaSession) }
        if target.isSelected { accessibilityTraits.insert(.selected) }
        if !target.isEnabled { accessibilityTraits.insert(.notEnabled) }
        action = target.isEnabled ? target.action : nil
    }

    override func accessibilityActivate() -> Bool {
        action?()
        return action != nil
    }
}

struct StageViewHost: UIViewRepresentable {
    let stage: Stage
    func makeUIView(context: Context) -> StageView { stage.view }
    func updateUIView(_ view: StageView, context: Context) {}
}
#else
nonisolated final class StageElement: NSAccessibilityElement {
    private var action: (@MainActor () -> Void)?

    @MainActor init(container: StageView) {
        super.init()
        setAccessibilityParent(container)
        setAccessibilityRole(.button)
    }

    @MainActor func show(_ target: PressTarget, frame: CGRect, viewHeight: CGFloat) {
        setAccessibilityIdentifier(target.id)
        setAccessibilityLabel(target.label)
        setAccessibilityValue(target.status as Any?)
        setAccessibilitySelected(target.isSelected)
        setAccessibilityEnabled(target.isEnabled)
        // AppKit measures up from the bottom of the parent.
        setAccessibilityFrameInParentSpace(CGRect(x: frame.minX, y: viewHeight - frame.maxY, width: frame.width, height: frame.height))
        if target.isEnabled {
            let press = target.action
            action = { press() }
        } else {
            action = nil
        }
    }

    override func accessibilityPerformPress() -> Bool {
        // AppKit only presses on the main thread.
        guard let action else { return false }
        MainActor.assumeIsolated { action() }
        return true
    }
}

struct StageViewHost: NSViewRepresentable {
    let stage: Stage
    func makeNSView(context: Context) -> StageView { stage.view }
    func updateNSView(_ view: StageView, context: Context) {}
}
#endif
