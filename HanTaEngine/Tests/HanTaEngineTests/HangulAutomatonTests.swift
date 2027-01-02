import XCTest
@testable import HanTaEngine

final class HangulAutomatonTests: XCTestCase {
    func testWords() {
        XCTAssertEqual(typed("dkssudgktpdy"), "안녕하세요")
        XCTAssertEqual(typed("eogksalsrnr"), "대한민국")
        XCTAssertEqual(typed("RhcdlvuTek"), "꽃이폈다")
        XCTAssertEqual(typed("rhkswp dnjs"), "관제 원")
    }

    func testLoneJamo() {
        XCTAssertEqual(typed("zzz"), "ㅋㅋㅋ")
        XCTAssertEqual(typed("bb"), "ㅠㅠ")
        XCTAssertEqual(typed("rr"), "ㄱㄱ", "two-set never turns ㄱㄱ into ㄲ")
        XCTAssertEqual(typed("kr"), "ㅏㄱ", "a syllable without an initial takes no final")
        XCTAssertEqual(typed("hk"), "ㅘ")
    }

    func testFinalMovesToNextSyllable() {
        XCTAssertEqual(typed("dksk"), "아나")
        XCTAssertEqual(typed("ekfrdl"), "닭이")
        XCTAssertEqual(typed("ekfrl"), "달기", "a compound final gives away only its second half")
        XCTAssertEqual(typed("rkTj"), "가써", "ㅆ is one consonant, not a compound")
    }

    func testConsonantsThatCannotBeFinals() {
        XCTAssertEqual(typed("rkE"), "가ㄸ")
        XCTAssertEqual(typed("rkQk"), "가빠")
        XCTAssertEqual(typed("rkWk"), "가짜")
    }

    func testDeleteRemovesOneJamoAtATime() {
        var typist = Typist()
        typist.type("rhkfr")
        var steps = [typist.visible]
        while !typist.state.composition.isEmpty {
            typist.type("<")
            steps.append(typist.visible)
        }
        XCTAssertEqual(steps, ["괅", "괄", "과", "고", "ㄱ", ""])
        XCTAssertEqual(typist.passed, "", "Delete stays inside the composition")
        typist.document = "가"
        typist.type("<")
        XCTAssertEqual(typist.visible, "", "with nothing to compose, Delete reaches the app")
    }

    /// Types all 11,172 modern syllables, then deletes each one again.
    func testEverySyllable() {
        for initial in JamoTable.initials {
            for medial in JamoTable.medials {
                for final in [nil] + JamoTable.finals.map(Optional.some) {
                    let medials = JamoTable.medialParts[medial].map { [$0.first, $0.second] } ?? [medial]
                    let finals = final.map { f in JamoTable.finalParts[f].map { [$0.first, $0.second] } ?? [f] } ?? []
                    let keys = [Jamo.consonant(initial)] + medials.map(Jamo.vowel) + finals.map(Jamo.consonant)

                    var state = Composition()
                    for key in keys {
                        let result = HangulAutomaton.add(key, to: state)
                        XCTAssertEqual(result.commit, "")
                        state = result.state
                    }
                    let expected = String([initial, medial] + (final.map { [$0] } ?? []))
                    XCTAssertEqual(compatibilityJamo(state.text), expected)

                    for _ in keys { state = HangulAutomaton.deleteBackward(state) }
                    XCTAssertTrue(state.isEmpty)
                }
            }
        }
    }

    /// Whatever is typed, no jamo is lost, added or reordered.
    func testRandomTypingKeepsEveryJamo() {
        var random = SplitMix64(state: 20270101)
        let keys: [Jamo] = Array("ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎ").map(Jamo.consonant)
            + Array("ㅏㅐㅑㅒㅓㅔㅕㅖㅗㅛㅜㅠㅡㅣ").map(Jamo.vowel)
        for _ in 0..<2_000 {
            var state = Composition()
            var output = ""
            var pressed = ""
            for _ in 0..<30 {
                let key = keys.randomElement(using: &random)!
                switch key { case .consonant(let c), .vowel(let c): pressed.append(c) }
                let result = HangulAutomaton.add(key, to: state)
                output += result.commit
                state = result.state
            }
            XCTAssertEqual(singleJamo(output + state.text), pressed)
        }
    }

    // Decomposes with Foundation's Unicode tables rather than the engine's own, as an independent check.
    private func compatibilityJamo(_ text: String) -> String {
        String(text.decomposedStringWithCanonicalMapping.unicodeScalars.map { scalar -> Character in
            switch scalar.value {
            case 0x1100...0x1112: return JamoTable.initials[Int(scalar.value - 0x1100)]
            case 0x1161...0x1175: return JamoTable.medials[Int(scalar.value - 0x1161)]
            case 0x11A8...0x11C2: return JamoTable.finals[Int(scalar.value - 0x11A8)]
            default: return Character(scalar)
            }
        })
    }

    private func singleJamo(_ text: String) -> String {
        compatibilityJamo(text).reduce(into: "") { result, c in
            let parts = JamoTable.medialParts[c] ?? JamoTable.finalParts[c]
            result += parts.map { String([$0.first, $0.second]) } ?? String(c)
        }
    }
}

struct SplitMix64: RandomNumberGenerator {
    var state: UInt64

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
