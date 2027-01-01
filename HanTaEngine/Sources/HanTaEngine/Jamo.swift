/// One key press on the two-set (dubeolsik) layout, written as a compatibility jamo such as `ㄱ` or `ㅏ`.
public enum Jamo: Equatable, Hashable, Sendable {
    case consonant(Character)
    case vowel(Character)
}

/// Jamo tables in the order Unicode uses to compose a precomposed syllable (U+AC00...U+D7A3).
enum JamoTable {
    static let initials = Array("ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎ")
    static let medials = Array("ㅏㅐㅑㅒㅓㅔㅕㅖㅗㅘㅙㅚㅛㅜㅝㅞㅟㅠㅡㅢㅣ")
    /// Index 0 in Unicode means "no final", so these start at 1.
    static let finals = Array("ㄱㄲㄳㄴㄵㄶㄷㄹㄺㄻㄼㄽㄾㄿㅀㅁㅂㅄㅅㅆㅇㅈㅊㅋㅌㅍㅎ")

    static let compoundMedials: [Pair: Character] = [
        Pair("ㅗ", "ㅏ"): "ㅘ", Pair("ㅗ", "ㅐ"): "ㅙ", Pair("ㅗ", "ㅣ"): "ㅚ",
        Pair("ㅜ", "ㅓ"): "ㅝ", Pair("ㅜ", "ㅔ"): "ㅞ", Pair("ㅜ", "ㅣ"): "ㅟ",
        Pair("ㅡ", "ㅣ"): "ㅢ",
    ]
    static let compoundFinals: [Pair: Character] = [
        Pair("ㄱ", "ㅅ"): "ㄳ", Pair("ㄴ", "ㅈ"): "ㄵ", Pair("ㄴ", "ㅎ"): "ㄶ",
        Pair("ㄹ", "ㄱ"): "ㄺ", Pair("ㄹ", "ㅁ"): "ㄻ", Pair("ㄹ", "ㅂ"): "ㄼ", Pair("ㄹ", "ㅅ"): "ㄽ",
        Pair("ㄹ", "ㅌ"): "ㄾ", Pair("ㄹ", "ㅍ"): "ㄿ", Pair("ㄹ", "ㅎ"): "ㅀ", Pair("ㅂ", "ㅅ"): "ㅄ",
    ]

    static let medialParts = Dictionary(uniqueKeysWithValues: compoundMedials.map { ($1, $0) })
    static let finalParts = Dictionary(uniqueKeysWithValues: compoundFinals.map { ($1, $0) })

    struct Pair: Hashable, Sendable {
        let first: Character
        let second: Character

        init(_ first: Character, _ second: Character) {
            self.first = first
            self.second = second
        }
    }
}
