import Carbon.HIToolbox
import Foundation

/// Combines dead keys in Latin mode, such as Option+N and then N for "ñ".
///
/// macOS does this for its own keyboard layouts, but not for keys that an input method passes through: there the accent is
/// simply lost. So HanTa asks the current layout itself, and only steps in from a dead key until the key after it.
struct DeadKeys {
    enum Outcome: Equatable {
        /// Not ours. The app gets the key.
        case pass
        /// A dead key: show its accent and wait for the next key.
        case wait(accent: String)
        /// The finished text.
        case insert(String)
        /// Insert the accent by itself, and the app gets the key as well.
        case insertAndPass(String)
        /// Delete or Esc takes the accent back.
        case cancel
    }

    private(set) var accent: String?
    private var state: UInt32 = 0

    mutating func reset() { self = DeadKeys() }

    /// - Parameter layout: `uchr` data of the keyboard layout.
    mutating func handle(keyCode: UInt16, shift: Bool, option: Bool, capsLock: Bool, layout: Data) -> Outcome {
        let modifiers = UInt32((shift ? shiftKey : 0) | (option ? optionKey : 0) | (capsLock ? alphaLock : 0)) >> 8
        let pending = accent
        let text = Self.translate(keyCode, modifiers, layout, state: &state)

        // The state alone is not enough: it can stay set after the character is finished.
        if state != 0, text.isEmpty {
            var none: UInt32 = 0
            let accent = Self.translate(
                keyCode, modifiers, layout, options: OptionBits(kUCKeyTranslateNoDeadKeysMask), state: &none)
            self.accent = accent
            return .wait(accent: accent)
        }
        reset()
        guard let pending else { return .pass }
        if Int(keyCode) == kVK_Delete || Int(keyCode) == kVK_Escape { return .cancel }
        let isText = !text.isEmpty && text.unicodeScalars.allSatisfy { !CharacterSet.controlCharacters.contains($0) }
        return isText ? .insert(text) : .insertAndPass(pending)
    }

    /// The layout under the input method, which is the one that passed keys are typed with.
    static var currentLayout: Data? {
        layoutData(of: TISCopyCurrentKeyboardLayoutInputSource().takeRetainedValue())
    }

    static func layoutData(of source: TISInputSource) -> Data? {
        guard let data = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData) else { return nil }
        return Unmanaged<CFData>.fromOpaque(data).takeUnretainedValue() as Data
    }

    private static func translate(
        _ keyCode: UInt16, _ modifiers: UInt32, _ layout: Data, options: OptionBits = 0, state: inout UInt32
    ) -> String {
        var characters = [UniChar](repeating: 0, count: 8)
        var length = 0
        let status = layout.withUnsafeBytes { bytes in
            UCKeyTranslate(
                bytes.bindMemory(to: UCKeyboardLayout.self).baseAddress, keyCode, UInt16(kUCKeyActionDown), modifiers,
                UInt32(LMGetKbdType()), options, &state, characters.count, &length, &characters)
        }
        return status == noErr ? String(utf16CodeUnits: characters, count: length) : ""
    }
}
