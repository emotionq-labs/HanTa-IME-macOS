import XCTest
@testable import HanTaEngine

/// Types on a US QWERTY keyboard: "dkssud" stands for the physical keys, uppercase means Shift, "<" is Delete.
struct Typist {
    static let keyCodes: [Character: UInt16] = [
        "a": 0, "s": 1, "d": 2, "f": 3, "h": 4, "g": 5, "z": 6, "x": 7, "c": 8, "v": 9, "b": 11, "q": 12, "w": 13,
        "e": 14, "r": 15, "y": 16, "t": 17, "1": 18, "o": 31, "u": 32, "i": 34, "p": 35, "\n": 36, "l": 37, "j": 38,
        "k": 40, ",": 43, "n": 45, "m": 46, ".": 47, " ": 49, "<": 51,
    ]

    var state = InputState()
    var switchKey = SwitchKey.shiftSpace
    var candidates: (String, String) -> [Hanja] = { _, _ in [] }
    /// Words that were ready to be remembered.
    var words: [String] = []
    /// What the document would contain, without the composition.
    var document = ""
    /// Keys that reached the app.
    var passed = ""

    var visible: String { document + state.composition.text }

    mutating func type(_ keys: String) {
        for key in keys {
            let lower = Character(key.lowercased())
            press(key, Self.keyCodes[lower]!, key.isUppercase ? .shift : [])
        }
    }

    @discardableResult
    mutating func press(_ key: Character, _ keyCode: UInt16, _ modifiers: KeyModifiers) -> InputResult {
        let result = send(.keyDown(keyCode: keyCode, modifiers: modifiers))
        if !result.isConsumed {
            passed.append(key)
            if key == "<" { _ = document.popLast() } else if modifiers.isSubset(of: .shift) { document.append(key) }
        }
        return result
    }

    @discardableResult
    mutating func send(_ input: KeyInput) -> InputResult {
        let result = InputRouter.handle(input, state: state, switchKey: switchKey, candidates: candidates)
        document.removeLast(result.replacedCount)
        document += result.commit
        if let word = result.word { words.append(word.reading + word.character) }
        state = result.state
        return result
    }
}

func typed(_ keys: String) -> String {
    var typist = Typist()
    typist.type(keys)
    return typist.visible
}
