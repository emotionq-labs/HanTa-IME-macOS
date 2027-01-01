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
    /// True between pressing right Command alone and releasing it, as long as no other key was pressed.
    var rightCommandIsAlone = false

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
}

/// Decides what every key does: whether HanTa consumes it, what gets committed and what is being composed.
///
/// | Key | Hangul mode | Latin mode |
/// |---|---|---|
/// | Switch key | commit, switch | switch |
/// | Jamo key, with or without Shift | compose, consume | pass |
/// | Delete while composing | remove one jamo, consume | – |
/// | With Command, Control or Option | commit, pass | pass |
/// | Anything else (Space, Return, arrows, digits, punctuation) | commit, pass | pass |
public enum InputRouter {
    public static func handle(_ input: KeyInput, state: InputState, switchKey: SwitchKey) -> InputResult {
        switch input {
        case .modifiersChanged(let keyCode, let modifiers):
            return modifiersChanged(keyCode: keyCode, modifiers: modifiers, state: state, switchKey: switchKey)
        case .keyDown(let keyCode, let modifiers):
            return keyDown(keyCode: keyCode, modifiers: modifiers, state: state, switchKey: switchKey)
        }
    }

    /// Ends the composition, for focus changes and whenever HanTa stops handling keys.
    public static func flush(_ state: InputState) -> InputResult {
        var next = state
        next.composition = Composition()
        next.rightCommandIsAlone = false
        return InputResult(state: next, commit: state.composition.text, isConsumed: false)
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
        return InputResult(state: state, commit: commit, isConsumed: true)
    }

    private static func modifiersChanged(
        keyCode: UInt16, modifiers: KeyModifiers, state: InputState, switchKey: SwitchKey
    ) -> InputResult {
        var state = state
        let wasAlone = state.rightCommandIsAlone
        state.rightCommandIsAlone = keyCode == KeyCode.rightCommand && modifiers == .command
        if switchKey == .rightCommand, wasAlone, keyCode == KeyCode.rightCommand, modifiers.isEmpty {
            return toggleMode(state, isConsumed: false)
        }
        return InputResult(state: state, commit: "", isConsumed: false)
    }

    private static func toggleMode(_ state: InputState, isConsumed: Bool) -> InputResult {
        var result = flush(state)
        result.state.mode = state.mode.toggled
        result.isConsumed = isConsumed
        return result
    }
}
