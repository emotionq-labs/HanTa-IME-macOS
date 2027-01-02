public enum InputMode: String, Equatable, Sendable {
    case hangul
    case latin

    public var toggled: InputMode { self == .hangul ? .latin : .hangul }
}

/// The key that switches between Hangul and Latin. All of them are seen through InputMethodKit, without any permission.
public enum SwitchKey: String, CaseIterable, Sendable {
    case shiftSpace
    case rightCommand
}

/// Modifier keys that matter to an input method. Caps Lock, fn and the keypad flag are left out on purpose: they are also
/// set on plain letters and arrow keys.
public struct KeyModifiers: OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }

    public static let shift = KeyModifiers(rawValue: 1)
    public static let control = KeyModifiers(rawValue: 2)
    public static let option = KeyModifiers(rawValue: 4)
    public static let command = KeyModifiers(rawValue: 8)
}

public enum KeyInput: Equatable, Sendable {
    case keyDown(keyCode: UInt16, modifiers: KeyModifiers)
    /// A modifier key went up or down; `modifiers` is the state after the change.
    case modifiersChanged(keyCode: UInt16, modifiers: KeyModifiers)
}

public struct InputState: Equatable, Sendable {
    public var mode: InputMode
    public var composition: Composition
    /// The open candidate list. It always belongs to `composition`.
    public internal(set) var conversion: Conversion?
    /// True between pressing right Command alone and releasing it, as long as no other key was pressed.
    var rightCommandIsAlone = false
    /// Hangul committed directly before the composition, with nothing in between. A remembered word may replace it.
    public internal(set) var preceding = ""
    /// Hanja chosen one after another, directly before the composition. They become a word when something else follows.
    var chain: Hanja?

    public init(mode: InputMode = .hangul, composition: Composition = Composition()) {
        self.mode = mode
        self.composition = composition
    }
}

public struct InputResult: Equatable, Sendable {
    public var state: InputState
    /// Text to insert before the new composition is shown.
    public var commit: String
    /// True when the key must not reach the app.
    public var isConsumed: Bool
    /// The Hanja or word that was just chosen.
    public var chosen: Hanja?
    /// How many syllables before the composition `commit` replaces as well. Not zero only for a word.
    public var replacedCount = 0
    /// Hanja that were converted in a row, for remembering them as a word.
    public var word: Hanja?
}

/// Decides what every key does: whether HanTa consumes it, what gets committed and what is being composed.
///
/// | Key | Hangul mode | Latin mode |
/// |---|---|---|
/// | Switch key | commit, switch | switch |
/// | Jamo key, with or without Shift | compose, consume | pass |
/// | Option+Return while composing | open the Hanja candidates, consume | – |
/// | Delete while composing | remove one jamo, consume | – |
/// | With Command, Control or Option | commit, pass | pass |
/// | Command or Control going down | commit, pass | pass |
/// | Anything else (Space, Return, arrows, digits, punctuation) | commit, pass | pass |
///
/// While the candidates are open, these keys are consumed. Any other key closes the list and then acts as above.
///
/// | Key | Effect |
/// |---|---|
/// | 1 to 9 | choose from the page |
/// | Return, Enter | choose the selected one |
/// | Up, Down | move the selection |
/// | Left, Right, Page Up, Page Down | turn the page |
/// | Esc, Delete, Option+Return | close the list and keep composing |
public enum InputRouter {
    /// Longer runs are more likely a sentence than a word.
    static let longestWord = 8

    /// - Parameter candidates: looks up the Hanja for a syllable, in the order to show them. The second argument is the Hangul
    ///   directly before it; a word may cover the end of that and the syllable.
    public static func handle(
        _ input: KeyInput, state: InputState, switchKey: SwitchKey,
        candidates: (_ syllable: String, _ preceding: String) -> [Hanja] = { _, _ in [] }
    ) -> InputResult {
        switch input {
        case .modifiersChanged(let keyCode, let modifiers):
            return modifiersChanged(keyCode: keyCode, modifiers: modifiers, state: state, switchKey: switchKey)
        case .keyDown(let keyCode, let modifiers):
            if let result = convert(keyCode: keyCode, modifiers: modifiers, state: state, candidates: candidates) {
                return result
            }
            var state = state
            state.conversion = nil
            return keyDown(keyCode: keyCode, modifiers: modifiers, state: state, switchKey: switchKey)
        }
    }

    /// Replaces the composition with a candidate, by its index in the whole list.
    public static func choose(_ index: Int, state: InputState) -> InputResult {
        guard let conversion = state.conversion, conversion.candidates.indices.contains(index) else {
            return InputResult(state: state, commit: "", isConsumed: true)
        }
        let hanja = conversion.candidates[index]
        var next = state
        next.composition = Composition()
        next.conversion = nil
        next.preceding = ""
        // Hangul in between ends the chain, and a word replaces that Hangul.
        next.chain = state.chain.map {
            Hanja(character: $0.character + hanja.character, reading: $0.reading + hanja.reading, gloss: "")
        } ?? hanja
        var result = InputResult(state: next, commit: hanja.character, isConsumed: true)
        result.chosen = hanja
        result.replacedCount = hanja.reading.count - 1
        return result
    }

    /// Ends the composition, for focus changes and whenever HanTa stops handling keys.
    public static func flush(_ state: InputState) -> InputResult {
        var next = state
        next.composition = Composition()
        next.conversion = nil
        next.rightCommandIsAlone = false
        next.preceding = ""
        next.chain = nil
        var result = InputResult(state: next, commit: state.composition.text, isConsumed: false)
        result.word = word(from: state.chain)
        return result
    }

    private static func word(from chain: Hanja?) -> Hanja? {
        chain.flatMap { (2...longestWord).contains($0.reading.count) ? $0 : nil }
    }

    /// Keys that open or drive the candidate list. Returns nil for every other key.
    private static func convert(
        keyCode: UInt16, modifiers: KeyModifiers, state: InputState, candidates: (String, String) -> [Hanja]
    ) -> InputResult? {
        var state = state
        state.rightCommandIsAlone = false
        let isTrigger = keyCode == KeyCode.return && modifiers == .option

        guard var conversion = state.conversion else {
            guard isTrigger, state.mode == .hangul, !state.composition.isEmpty else { return nil }
            // Without candidates the key still must not insert a line break in the middle of a word.
            state.conversion = Conversion(candidates: candidates(state.composition.text, state.preceding))
            return InputResult(state: state, commit: "", isConsumed: true)
        }

        if isTrigger {
            state.conversion = nil
            return InputResult(state: state, commit: "", isConsumed: true)
        }
        guard modifiers.isEmpty else { return nil }
        if let digit = KeyCode.digits[keyCode] {
            let index = conversion.pageRange.lowerBound + digit - 1
            return choose(conversion.pageRange.contains(index) ? index : -1, state: state)
        }
        switch keyCode {
        case KeyCode.return, KeyCode.keypadEnter: return choose(conversion.selected, state: state)
        case KeyCode.upArrow: conversion.move(by: -1)
        case KeyCode.downArrow: conversion.move(by: 1)
        case KeyCode.leftArrow, KeyCode.pageUp: conversion.turnPage(by: -1)
        case KeyCode.rightArrow, KeyCode.pageDown: conversion.turnPage(by: 1)
        case KeyCode.escape, KeyCode.delete:
            state.conversion = nil
            return InputResult(state: state, commit: "", isConsumed: true)
        default: return nil
        }
        state.conversion = conversion
        return InputResult(state: state, commit: "", isConsumed: true)
    }

    private static func keyDown(
        keyCode: UInt16, modifiers: KeyModifiers, state: InputState, switchKey: SwitchKey
    ) -> InputResult {
        var state = state
        state.rightCommandIsAlone = false

        if switchKey == .shiftSpace, keyCode == KeyCode.space, modifiers == .shift {
            return toggleMode(state, isConsumed: true)
        }
        guard state.mode == .hangul else {
            return InputResult(state: state, commit: "", isConsumed: false)
        }
        guard modifiers.isSubset(of: .shift) else { return flush(state) }

        if keyCode == KeyCode.delete, !state.composition.isEmpty {
            state.composition = HangulAutomaton.deleteBackward(state.composition)
            return InputResult(state: state, commit: "", isConsumed: true)
        }
        guard let jamo = DubeolsikLayout.jamo(keyCode: keyCode, shift: modifiers.contains(.shift)) else {
            return flush(state)
        }
        let (composition, commit) = HangulAutomaton.add(jamo, to: state.composition)
        state.composition = composition
        var result = InputResult(state: state, commit: commit, isConsumed: true)
        if !commit.isEmpty {
            result.word = word(from: state.chain)
            result.state.chain = nil
            result.state.preceding = String((state.preceding + commit).suffix(longestWord - 1))
        }
        return result
    }

    private static func modifiersChanged(
        keyCode: UInt16, modifiers: KeyModifiers, state: InputState, switchKey: SwitchKey
    ) -> InputResult {
        // The menu takes shortcuts such as Command+A before an input method sees them, and some apps (Xcode) do not say that the
        // composition ended. So it must end here.
        let result = modifiers.isDisjoint(with: [.command, .control]) ? nil : flush(state)
        var state = state
        let wasAlone = state.rightCommandIsAlone
        if let result { state = result.state }
        state.rightCommandIsAlone = keyCode == KeyCode.rightCommand && modifiers == .command
        if switchKey == .rightCommand, wasAlone, keyCode == KeyCode.rightCommand, modifiers.isEmpty {
            return toggleMode(state, isConsumed: false)
        }
        var passed = InputResult(state: state, commit: result?.commit ?? "", isConsumed: false)
        passed.word = result?.word
        return passed
    }

    private static func toggleMode(_ state: InputState, isConsumed: Bool) -> InputResult {
        var result = flush(state)
        result.state.mode = state.mode.toggled
        result.isConsumed = isConsumed
        return result
    }
}
