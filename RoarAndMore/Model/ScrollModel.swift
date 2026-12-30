import CoreGraphics
import Foundation

/// Scroll position along one axis: dragging, a gentle glide after release,
/// a soft stop at each end, and optional snapping to pages.
nonisolated struct ScrollModel {
    private(set) var offset: CGFloat = 0
    private(set) var velocity: CGFloat = 0
    private(set) var isDragging = false
    /// How fast the content is moving on its own, in points per second.
    private(set) var speed: CGFloat = 0
    private var target: CGFloat?

    /// Furthest the content can scroll.
    var limit: CGFloat = 0
    /// Distance between pages, or nil to scroll freely.
    var page: CGFloat?

    var isMoving: Bool { isDragging || target != nil || abs(velocity) > 0 || overshoot != 0 }

    var pageIndex: Int {
        guard let page, page > 0 else { return 0 }
        return Int((clamped(target ?? offset) / page).rounded())
    }

    private var overshoot: CGFloat { offset - clamped(offset) }

    func clamped(_ value: CGFloat) -> CGFloat { min(max(value, 0), max(limit, 0)) }

    /// Settles at once, letting go of any drag.
    mutating func jump(to value: CGFloat) {
        isDragging = false
        offset = clamped(value)
        velocity = 0
        target = nil
    }

    mutating func glide(to value: CGFloat) {
        velocity = 0
        target = clamped(value)
    }

    mutating func beginDrag() {
        isDragging = true
        velocity = 0
        target = nil
    }

    mutating func drag(by delta: CGFloat) {
        // Past either end the content follows at a third of the speed.
        offset += overshoot == 0 ? delta : delta / 3
    }

    mutating func endDrag(velocity release: CGFloat) {
        isDragging = false
        guard let page, page > 0 else {
            velocity = max(-3500, min(3500, release))
            return
        }
        // Move at most one page per swipe so animals never whizz past.
        let current = offset / page
        var next = current.rounded()
        if release > 250 { next = current.rounded(.down) + 1 }
        if release < -250 { next = current.rounded(.up) - 1 }
        glide(to: next * page)
    }

    /// Direct movement from a mouse wheel or trackpad.
    mutating func wheel(by delta: CGFloat) {
        velocity = 0
        target = nil
        offset = clamped(offset + delta)
    }

    mutating func step(_ seconds: CGFloat) {
        guard !isDragging, seconds > 0 else { return }
        let before = offset
        defer { speed = isMoving ? abs(offset - before) / seconds : 0 }
        let goal = target ?? (overshoot != 0 ? clamped(offset) : nil)
        if let goal {
            offset += (goal - offset) * (1 - exp(-seconds * 11))
            if abs(goal - offset) < 0.4 {
                offset = goal
                target = nil
            }
            velocity = 0
        } else if velocity != 0 {
            offset += velocity * seconds
            velocity *= exp(-seconds * 2.6)
            if abs(velocity) < 8 { velocity = 0 }
        }
    }
}
