import AppKit
import InputMethodKit

/// The only way HanTa talks to the app being typed into. All direct `IMKTextInput` calls stay in this file.
protocol TextClient {
    /// Bundle ID of the app.
    var app: String? { get }
    func insert(_ text: String)
    /// True when the app confirms that this text is directly before the composition.
    func isPreceded(by text: String) -> Bool
    /// Replaces the composition and the text before it. Call only after `isPreceded(by:)` confirmed that text.
    func insert(_ text: String, replacing preceding: String, and composition: String)
    /// Shows the composition underlined at the cursor. An empty string removes it.
    func showComposition(_ text: String)
    /// Screen rectangle of the line that holds the cursor, if the app reports one.
    func cursorRect() -> NSRect?
}

struct IMKTextClient: TextClient {
    /// "Wherever the cursor or the composition is". Explicit ranges are unreliable across apps.
    private static let atCursor = NSRange(location: NSNotFound, length: 0)

    private let client: any IMKTextInput

    init?(_ sender: Any?) {
        guard let client = sender as? any IMKTextInput else { return nil }
        self.client = client
    }

    var app: String? { client.bundleIdentifier() }

    func insert(_ text: String) {
        client.insertText(text, replacementRange: Self.atCursor)
    }

    func isPreceded(by text: String) -> Bool {
        guard let range = range(of: text) else { return false }
        return client.attributedSubstring(from: range)?.string == text
    }

    func insert(_ text: String, replacing preceding: String, and composition: String) {
        guard let range = range(of: preceding) else { return }
        // While something is composed, Safari and VS Code ignore the range and replace only the composition. So end it first.
        insert(composition)
        client.insertText(
            text, replacementRange: NSRange(location: range.location, length: range.length + composition.utf16.count))
    }

    /// Where the text is, if it ends at the composition.
    private func range(of preceding: String) -> NSRange? {
        let marked = client.markedRange(), length = preceding.utf16.count
        guard marked.location != NSNotFound, marked.length > 0, marked.location >= length else { return nil }
        return NSRange(location: marked.location - length, length: length)
    }

    func showComposition(_ text: String) {
        let marked = NSAttributedString(
            string: text, attributes: [.underlineStyle: NSUnderlineStyle.single.rawValue])
        client.setMarkedText(
            marked, selectionRange: NSRange(location: text.utf16.count, length: 0), replacementRange: Self.atCursor)
    }

    func cursorRect() -> NSRect? {
        var rect = NSRect.zero
        _ = client.attributes(forCharacterIndex: 0, lineHeightRectangle: &rect)
        return rect.height > 0 ? rect : nil
    }
}
