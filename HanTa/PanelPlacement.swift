import AppKit

extension NSScreen {
    static func containing(_ rect: NSRect) -> NSScreen? {
        // A cursor can be reported with no width, which would never intersect anything.
        screens.first { $0.frame.intersects(rect.insetBy(dx: -1, dy: 0)) }
    }
}

extension NSRect {
    /// Where to put a panel: below the cursor, or above it when there is no room, and never off the screen.
    static func origin(near cursor: NSRect, x: CGFloat, size: NSSize, gap: CGFloat, in visible: NSRect) -> NSPoint {
        let x = max(min(x, visible.maxX - size.width), visible.minX)
        let below = cursor.minY - gap - size.height
        let y = below >= visible.minY ? below : min(cursor.maxY + gap, visible.maxY - size.height)
        return NSPoint(x: x, y: y)
    }
}
