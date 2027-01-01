import AppKit
import HanTaEngine

/// A small badge next to the cursor that shows the new mode for a moment after switching.
final class ModeIndicator {
    static let shared = ModeIndicator()

    private static let size = NSSize(width: 36, height: 32)
    private static let gap: CGFloat = 6
    private static let duration: TimeInterval = 0.9

    private let label = NSTextField(labelWithString: "")
    private var hideTimer: Timer?

    private lazy var panel: NSPanel = {
        let panel = NSPanel(
            contentRect: NSRect(origin: .zero, size: Self.size), styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered, defer: true)
        panel.level = .popUpMenu
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.ignoresMouseEvents = true
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]

        let background = NSBox(frame: NSRect(origin: .zero, size: Self.size))
        background.boxType = .custom
        background.borderWidth = 0
        background.cornerRadius = 8
        background.fillColor = NSColor(srgbRed: 0.09, green: 0.13, blue: 0.12, alpha: 1)
        label.font = .systemFont(ofSize: 17, weight: .bold)
        label.textColor = .white
        label.translatesAutoresizingMaskIntoConstraints = false
        background.contentView?.addSubview(label)
        panel.contentView = background
        NSLayoutConstraint.activate([
            label.centerXAnchor.constraint(equalTo: background.centerXAnchor),
            label.centerYAnchor.constraint(equalTo: background.centerYAnchor),
        ])
        return panel
    }()

    func show(_ mode: InputMode, near cursor: NSRect?) {
        guard let cursor, let screen = NSScreen.screens.first(where: { $0.frame.intersects(cursor.insetBy(dx: -1, dy: 0)) })
        else { return }
        label.stringValue = mode == .hangul ? "한" : "A"
        panel.setFrameOrigin(Self.origin(cursor: cursor, visible: screen.visibleFrame))
        panel.orderFrontRegardless()

        hideTimer?.invalidate()
        hideTimer = Timer.scheduledTimer(withTimeInterval: Self.duration, repeats: false) { [weak self] _ in
            self?.hide()
        }
    }

    func hide() {
        hideTimer?.invalidate()
        hideTimer = nil
        panel.orderOut(nil)
    }

    /// Below the cursor, or above it at the bottom edge of the screen.
    static func origin(cursor: NSRect, visible: NSRect) -> NSPoint {
        let x = min(max(cursor.minX - size.width / 2, visible.minX), visible.maxX - size.width)
        let below = cursor.minY - gap - size.height
        return NSPoint(x: x, y: below >= visible.minY ? below : cursor.maxY + gap)
    }
}
