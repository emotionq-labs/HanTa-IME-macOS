/// Virtual key codes HanTa looks at. They name physical positions, so they do not change with the keyboard layout.
public enum KeyCode {
    public static let space: UInt16 = 49
    public static let delete: UInt16 = 51
    public static let rightCommand: UInt16 = 54
}

/// The two-set (dubeolsik) layout, keyed by physical position so that it also works on Dvorak and Colemak.
public enum DubeolsikLayout {
    public static func jamo(keyCode: UInt16, shift: Bool) -> Jamo? {
        if shift, let shifted = shifted[keyCode] { return shifted }
        return base[keyCode]
    }

    private static let base: [UInt16: Jamo] = [
        12: .consonant("ㅂ"), 13: .consonant("ㅈ"), 14: .consonant("ㄷ"), 15: .consonant("ㄱ"), 17: .consonant("ㅅ"),
        16: .vowel("ㅛ"), 32: .vowel("ㅕ"), 34: .vowel("ㅑ"), 31: .vowel("ㅐ"), 35: .vowel("ㅔ"),
        0: .consonant("ㅁ"), 1: .consonant("ㄴ"), 2: .consonant("ㅇ"), 3: .consonant("ㄹ"), 5: .consonant("ㅎ"),
        4: .vowel("ㅗ"), 38: .vowel("ㅓ"), 40: .vowel("ㅏ"), 37: .vowel("ㅣ"),
        6: .consonant("ㅋ"), 7: .consonant("ㅌ"), 8: .consonant("ㅊ"), 9: .consonant("ㅍ"),
        11: .vowel("ㅠ"), 45: .vowel("ㅜ"), 46: .vowel("ㅡ"),
    ]

    private static let shifted: [UInt16: Jamo] = [
        12: .consonant("ㅃ"), 13: .consonant("ㅉ"), 14: .consonant("ㄸ"), 15: .consonant("ㄲ"), 17: .consonant("ㅆ"),
        31: .vowel("ㅒ"), 35: .vowel("ㅖ"),
    ]
}
