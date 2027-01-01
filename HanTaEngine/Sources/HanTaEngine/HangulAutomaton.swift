/// The syllable being composed. An empty value means nothing is being composed.
///
/// Only the automaton creates non-empty values, so the parts are always valid: a final implies an initial and a medial.
public struct Composition: Equatable, Sendable {
    var initial: Character?
    var medial: Character?
    var final: Character?

    public init() {}

    init(initial: Character? = nil, medial: Character? = nil, final: Character? = nil) {
        self.initial = initial
        self.medial = medial
        self.final = final
    }

    public var isEmpty: Bool { initial == nil && medial == nil }

    /// What the user sees: a precomposed syllable, or a lone jamo while the syllable is incomplete.
    public var text: String {
        guard let initial, let medial else {
            return (initial ?? medial).map { String($0) } ?? ""
        }
        guard let i = JamoTable.initials.firstIndex(of: initial),
              let m = JamoTable.medials.firstIndex(of: medial)
        else { return String([initial, medial]) }
        let f = final.flatMap { JamoTable.finals.firstIndex(of: $0) }.map { $0 + 1 } ?? 0
        return UnicodeScalar(UInt32(0xAC00 + (i * 21 + m) * 28 + f)).map { String($0) } ?? ""
    }
}

/// Two-set Hangul composition as pure functions: `(state, key) -> (new state, text to commit)`.
public enum HangulAutomaton {
    public static func add(_ jamo: Jamo, to state: Composition) -> (state: Composition, commit: String) {
        switch jamo {
        case .consonant(let c): return add(consonant: c, to: state)
        case .vowel(let v): return add(vowel: v, to: state)
        }
    }

    /// Removes the last jamo that was typed. Returns an empty composition when nothing is left.
    public static func deleteBackward(_ state: Composition) -> Composition {
        var next = state
        if let final = state.final {
            next.final = JamoTable.finalParts[final]?.first
        } else if let medial = state.medial {
            next.medial = JamoTable.medialParts[medial]?.first
        } else {
            next.initial = nil
        }
        return next
    }

    private static func add(consonant c: Character, to state: Composition) -> (Composition, String) {
        // A final needs a full "initial + medial" syllable before it.
        if state.initial != nil, state.medial != nil {
            var next = state
            if let final = state.final {
                if let compound = JamoTable.compoundFinals[.init(final, c)] {
                    next.final = compound
                    return (next, "")
                }
            } else if JamoTable.finals.contains(c) {  // ㄸ, ㅃ and ㅉ cannot be finals
                next.final = c
                return (next, "")
            }
        }
        return (Composition(initial: c), state.text)
    }

    private static func add(vowel v: Character, to state: Composition) -> (Composition, String) {
        // The last consonant of a final belongs to the next syllable once a vowel follows: 안 + ㅏ -> 아나.
        if let final = state.final {
            var previous = state
            let parts = JamoTable.finalParts[final]
            previous.final = parts?.first
            return (Composition(initial: parts?.second ?? final, medial: v), previous.text)
        }
        if let medial = state.medial {
            if let compound = JamoTable.compoundMedials[.init(medial, v)] {
                var next = state
                next.medial = compound
                return (next, "")
            }
            return (Composition(medial: v), state.text)
        }
        return (Composition(initial: state.initial, medial: v), "")
    }
}
