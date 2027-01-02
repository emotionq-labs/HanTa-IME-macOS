import AppKit
import InputMethodKit

/// Stands in for the app being typed into. It keeps text and composition the way a text view does.
final class FakeApp: NSObject, IMKTextInput {
    var id = "test"
    var text = ""
    private(set) var marked = ""
    private(set) var replacementRanges: [NSRange] = []
    /// Terminals, for example, do not let an input method read what is on screen.
    var isReadable = true

    /// What a person would see: the text followed by the composition.
    var visible: String { text + marked }

    func insertText(_ string: Any!, replacementRange: NSRange) {
        // Like Safari and VS Code: while something is composed, only the composition is replaced, whatever the range says.
        if replacementRange.location != NSNotFound, marked.isEmpty {
            text = (text as NSString).substring(to: replacementRange.location)
        }
        text += plain(string)
        marked = ""
        replacementRanges.append(replacementRange)
    }

    func setMarkedText(_ string: Any!, selectionRange: NSRange, replacementRange: NSRange) {
        marked = plain(string)
        replacementRanges.append(replacementRange)
    }

    func bundleIdentifier() -> String! { id }

    func attributes(
        forCharacterIndex index: Int, lineHeightRectangle rect: UnsafeMutablePointer<NSRect>!
    ) -> [AnyHashable: Any]! {
        rect.pointee = NSRect(x: 300, y: 400, width: 1, height: 18)
        return [:]
    }

    func markedRange() -> NSRange {
        marked.isEmpty
            ? NSRange(location: NSNotFound, length: 0) : NSRange(location: text.utf16.count, length: marked.utf16.count)
    }

    func attributedSubstring(from range: NSRange) -> NSAttributedString! {
        isReadable && range.upperBound <= visible.utf16.count
            ? NSAttributedString(string: (visible as NSString).substring(with: range)) : nil
    }

    private func plain(_ string: Any!) -> String {
        (string as? NSAttributedString)?.string ?? string as? String ?? ""
    }

    // HanTa uses none of the following.

    func selectedRange() -> NSRange { NSRange(location: text.utf16.count, length: 0) }
    func length() -> Int { text.utf16.count }
    func characterIndex(
        for point: NSPoint, tracking: IMKLocationToOffsetMappingMode, inMarkedRange: UnsafeMutablePointer<ObjCBool>!
    ) -> Int { 0 }
    func validAttributesForMarkedText() -> [Any]! { [] }
    func overrideKeyboard(withKeyboardNamed name: String!) {}
    func selectMode(_ identifier: String!) {}
    func supportsUnicode() -> Bool { true }
    func windowLevel() -> CGWindowLevel { 0 }
    func supportsProperty(_ property: TSMDocumentPropertyTag) -> Bool { false }
    func uniqueClientIdentifierString() -> String! { id }
    func string(from range: NSRange, actualRange: NSRangePointer!) -> String! { nil }
    func firstRect(forCharacterRange range: NSRange, actualRange: NSRangePointer!) -> NSRect { .zero }
}
