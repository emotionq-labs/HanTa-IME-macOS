import AppKit
import HanTaEngine

/// The list of Hanja below the cursor. Keys go to `InputRouter`; the window only draws and reports clicks.
final class CandidateWindow {
    static let shared = CandidateWindow()

    private static let gap: CGFloat = 6

    private let view = CandidateView()
    /// The cursor when the list opened. Some apps report a different place once the list is showing.
    private var cursor: NSRect?

    private lazy var panel: NSPanel = {
        let panel = NSPanel(
            contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        panel.level = .popUpMenu
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        panel.contentView = view
        return panel
    }()

    func show(_ conversion: Conversion, near reported: NSRect?, onChoose: @escaping (Int) -> Void) {
        view.conversion = conversion
        view.onChoose = onChoose
        if cursor == nil { cursor = reported.flatMap { NSScreen.containing($0) == nil ? nil : $0 } }
        // An app that does not report its cursor still gets a list, at the mouse pointer.
        let anchor = cursor ?? NSRect(origin: NSEvent.mouseLocation, size: NSSize(width: 1, height: 1))
        guard let screen = NSScreen.containing(anchor) ?? NSScreen.main else { return }

        let size = view.fittingSize
        let origin = NSRect.origin(
            near: anchor, x: anchor.minX - CandidateView.textInset, size: size, gap: Self.gap, in: screen.visibleFrame)
        panel.setFrame(NSRect(origin: origin, size: size), display: true)
        panel.invalidateShadow()
        panel.orderFrontRegardless()
    }

    func hide() {
        cursor = nil
        view.onChoose = nil
        panel.orderOut(nil)
    }
}

/// Draws one page of candidates: number, Hanja, and its meaning and reading.
final class CandidateView: NSView {
    static let textInset: CGFloat = 18

    private static let padding: CGFloat = 6
    private static let rowHeight: CGFloat = 34
    private static let footerHeight: CGFloat = 38
    private static let hanjaX: CGFloat = 42
    private static let minimumNameX: CGFloat = 84
    private static let minimumWidth: CGFloat = 240

    var conversion: Conversion? { didSet { needsDisplay = true } }
    var onChoose: ((Int) -> Void)?

    override var isFlipped: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    // The width follows the text, so longer glosses and translations are never cut off.
    override var fittingSize: NSSize {
        guard let conversion else { return .zero }
        let names = conversion.candidates[conversion.pageRange].map { text($0.name, .name, .text).size().width }
        let footer = text(Self.hint, .footer, .secondary).size().width + text(pageText, .footer, .secondary).size().width
        let width = max(
            Self.minimumWidth, nameX + (names.max() ?? 0) + Self.textInset, footer + Self.textInset * 2 + 24)
        return NSSize(
            width: ceil(width),
            height: Self.padding + CGFloat(conversion.pageRange.count) * Self.rowHeight + Self.footerHeight)
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let conversion else { return }
        let outline = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), xRadius: 12, yRadius: 12)
        NSColor.panel.setFill()
        outline.fill()
        NSColor.rule.setStroke()
        outline.stroke()

        for (row, index) in conversion.pageRange.enumerated() {
            let frame = rowFrame(row)
            let isSelected = index == conversion.selected
            if isSelected {
                NSColor.selection.setFill()
                NSBezierPath(roundedRect: frame, xRadius: 6, yRadius: 6).fill()
            }
            let hanja = conversion.candidates[index]
            let color: NSColor = isSelected ? .selectedText : .text
            draw(text("\(row + 1)", .number, isSelected ? .selectedText : .secondary), x: Self.textInset, in: frame)
            draw(text(hanja.character, .hanja, color), x: Self.hanjaX, in: frame)
            draw(text(hanja.name, .name, color), x: nameX, in: frame)
        }

        let footer = NSRect(
            x: 0, y: bounds.maxY - Self.footerHeight + Self.padding, width: bounds.width,
            height: Self.footerHeight - Self.padding)
        NSColor.rule.setFill()
        NSRect(x: Self.textInset, y: footer.minY, width: bounds.width - Self.textInset * 2, height: 1).fill()
        draw(text(Self.hint, .footer, .secondary), x: Self.textInset, in: footer)
        let page = text(pageText, .footer, .secondary)
        draw(page, x: bounds.maxX - Self.textInset - page.size().width, in: footer)
    }

    override func mouseUp(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        guard let range = conversion?.pageRange,
              let row = range.indices.map({ $0 - range.lowerBound }).first(where: { rowFrame($0).contains(point) })
        else { return }
        onChoose?(range.lowerBound + row)
    }

    private static let hint = String(localized: "candidates.hint")

    /// Words are wider than one Hanja.
    private var nameX: CGFloat {
        let widths = conversion.map { $0.candidates[$0.pageRange].map { text($0.character, .hanja, .text).size().width } }
        return max(Self.minimumNameX, Self.hanjaX + (widths?.max() ?? 0) + Self.textInset)
    }

    private var pageText: String { conversion.map { "\($0.page + 1) / \($0.pageCount)" } ?? "" }

    private func rowFrame(_ row: Int) -> NSRect {
        NSRect(
            x: Self.padding, y: Self.padding + CGFloat(row) * Self.rowHeight,
            width: bounds.width - Self.padding * 2, height: Self.rowHeight)
    }

    private func text(_ string: String, _ font: NSFont, _ color: NSColor) -> NSAttributedString {
        // Without the language, a Chinese or Japanese system would draw some Hanja with its own glyph shapes.
        let language = NSAttributedString.Key(kCTLanguageAttributeName as String)
        return NSAttributedString(string: string, attributes: [.font: font, .foregroundColor: color, language: "ko"])
    }

    private func draw(_ text: NSAttributedString, x: CGFloat, in frame: NSRect) {
        text.draw(at: NSPoint(x: x, y: frame.midY - text.size().height / 2))
    }
}

private extension NSFont {
    static let number = NSFont.monospacedDigitSystemFont(ofSize: 13, weight: .regular)
    static let hanja = NSFont(name: "AppleMyungjo", size: 24) ?? .systemFont(ofSize: 24)
    static let name = NSFont.systemFont(ofSize: 15)
    static let footer = NSFont.systemFont(ofSize: 12)
}

private extension NSColor {
    static let panel = adaptive(light: 0xFFFFFF, dark: 0x232B28)
    static let text = adaptive(light: 0x17211E, dark: 0xEDF2F0)
    static let secondary = adaptive(light: 0x51605A, dark: 0xA9B6B1)
    static let selection = adaptive(light: 0x0B6B57, dark: 0x8AD6C2)
    static let selectedText = adaptive(light: 0xFFFFFF, dark: 0x10201B)
    static let rule = adaptive(light: 0xE1E7E4, dark: 0x3B4642)

    private static func adaptive(light: UInt32, dark: UInt32) -> NSColor {
        NSColor(name: nil) { appearance in
            let hex = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light
            return NSColor(
                srgbRed: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
        }
    }
}
