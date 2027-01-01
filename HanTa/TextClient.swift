import AppKit
import InputMethodKit

/// The only way HanTa talks to the app being typed into. All direct `IMKTextInput` calls stay in this file.
protocol TextClient {
    /// Bundle ID of the app.
    var app: String? { get }
    func insert(_ text: String)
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
