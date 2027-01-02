import SQLite3
import XCTest
@testable import HanTaEngine

private func hanja(_ character: String, _ reading: String = "한") -> Hanja {
    Hanja(character: character, reading: reading, gloss: "")
}

final class HanjaConversionTests: XCTestCase {
    private let trigger = KeyInput.keyDown(keyCode: KeyCode.return, modifiers: .option)
    /// 20 candidates: three pages of 9, 9 and 2.
    private let list = (0..<20).map { hanja("字\($0)") }

    private func open(_ keys: String = "gks") -> Typist {
        var typist = Typist()
        typist.candidates = { [list] syllable, _ in syllable == "한" ? list : [] }
        typist.type(keys)
        XCTAssertTrue(typist.send(trigger).isConsumed)
        return typist
    }

    private func press(_ keyCode: UInt16, in typist: inout Typist) -> InputResult {
        typist.send(.keyDown(keyCode: keyCode, modifiers: []))
    }

    func testReturnChoosesTheSelected() {
        var typist = open()
        XCTAssertEqual(typist.visible, "한", "the syllable stays while choosing")
        _ = press(KeyCode.downArrow, in: &typist)
        let result = press(KeyCode.return, in: &typist)
        XCTAssertEqual(result.chosen, list[1])
        XCTAssertTrue(result.isConsumed)
        XCTAssertEqual(typist.visible, "字1")
        XCTAssertNil(typist.state.conversion)
        typist.type("rmf")
        XCTAssertEqual(typist.visible, "字1글")
    }

    func testDigitsChooseFromTheCurrentPage() {
        var typist = open()
        _ = press(KeyCode.rightArrow, in: &typist)
        _ = press(19, in: &typist)
        XCTAssertEqual(typist.visible, "字10")

        typist = open()
        _ = press(KeyCode.leftArrow, in: &typist)
        XCTAssertEqual(typist.state.conversion?.pageRange, 18..<20, "pages wrap around")
        XCTAssertTrue(press(20, in: &typist).isConsumed)
        XCTAssertNotNil(typist.state.conversion, "there is no third candidate on the last page")
        _ = press(84, in: &typist)
        XCTAssertEqual(typist.visible, "字19", "the keypad works too")
    }

    func testArrowsCrossPagesAndWrap() {
        var typist = open()
        for _ in 0..<9 { _ = press(KeyCode.downArrow, in: &typist) }
        XCTAssertEqual(typist.state.conversion?.page, 1)
        for _ in 0..<10 { _ = press(KeyCode.upArrow, in: &typist) }
        XCTAssertEqual(typist.state.conversion?.selected, 19)
    }

    func testClosingKeepsTheComposition() {
        for key in [KeyInput.keyDown(keyCode: KeyCode.escape, modifiers: []),
                    .keyDown(keyCode: KeyCode.delete, modifiers: []), trigger] {
            var typist = open()
            XCTAssertTrue(typist.send(key).isConsumed)
            XCTAssertNil(typist.state.conversion)
            XCTAssertEqual(typist.visible, "한")
            typist.type("k")
            XCTAssertEqual(typist.visible, "하나", "composition goes on")
        }
    }

    func testOtherKeysCloseTheListAndActNormally() {
        var typist = open()
        typist.type(" ")
        XCTAssertEqual(typist.document, "한 ")
        XCTAssertNil(typist.state.conversion)

        typist = open()
        typist.type("rmf")
        XCTAssertEqual(typist.visible, "한글")
        XCTAssertNil(typist.state.conversion)

        typist = open()
        typist.press(" ", KeyCode.space, .shift)
        XCTAssertEqual(typist.state.mode, .latin)
        XCTAssertNil(typist.state.conversion)

        typist = open()
        XCTAssertEqual(InputRouter.flush(typist.state).commit, "한")
        XCTAssertNil(InputRouter.flush(typist.state).state.conversion)
    }

    func testTriggerWithoutCandidatesKeepsComposing() {
        let typist = open("rk")
        XCTAssertNil(typist.state.conversion)
        XCTAssertEqual(typist.visible, "가")
    }

    func testTriggerWithoutCompositionReachesTheApp() {
        var typist = Typist()
        XCTAssertFalse(typist.send(trigger).isConsumed)
        typist.type("gks")
        typist.press(" ", KeyCode.space, .shift)
        XCTAssertFalse(typist.send(trigger).isConsumed, "Latin mode passes every key")
    }

    func testChoosingAnInvalidIndexDoesNothing() {
        let typist = open()
        XCTAssertEqual(InputRouter.choose(20, state: typist.state).state, typist.state)
        XCTAssertEqual(InputRouter.choose(0, state: InputState()).commit, "")
    }
}

final class WordTests: XCTestCase {
    private let trigger = KeyInput.keyDown(keyCode: KeyCode.return, modifiers: .option)
    private let dictionary = ["대": "大", "한": "韓", "민": "民", "국": "國"]

    private func typist(knowing words: [Hanja] = []) -> Typist {
        var typist = Typist()
        typist.candidates = { [dictionary] syllable, preceding in
            words.filter { (preceding + syllable).hasSuffix($0.reading) }
                + (dictionary[syllable].map { [hanja($0, syllable)] } ?? [])
        }
        return typist
    }

    private func convert(_ keys: String, in typist: inout Typist) {
        typist.type(keys)
        typist.send(trigger)
        typist.type("\n")
    }

    func testHanjaConvertedInARowBecomeAWord() {
        for end in ["dms ", " ", "\n", "<", "1"] {
            var typist = typist()
            convert("eo", in: &typist)
            convert("gks", in: &typist)
            XCTAssertEqual(typist.document, "大韓")
            XCTAssertEqual(typist.words, [], "it may go on")
            typist.type(end)
            typist.type(" ")
            XCTAssertEqual(typist.words, ["대한大韓"], "ended by \(end.debugDescription)")
        }
    }

    func testOtherTextEndsTheWord() {
        var typist = typist()
        convert("eo", in: &typist)
        typist.type(" ")
        convert("gks", in: &typist)
        convert("rksms", in: &typist)
        typist.type(" ")
        XCTAssertEqual(typist.words, [], "one Hanja is not a word")
        convert("eo", in: &typist)
        convert("rkgks", in: &typist)
        typist.type(" ")
        XCTAssertEqual(typist.words, [], "Hangul was in between")
    }

    func testLosingFocusEndsTheWordOnce() {
        var typist = typist()
        convert("eo", in: &typist)
        convert("gks", in: &typist)
        let result = InputRouter.flush(typist.state)
        XCTAssertEqual(result.word?.character, "大韓")
        XCTAssertNil(InputRouter.flush(result.state).word)
    }

    func testLongRunsAreNotRemembered() {
        var typist = typist()
        for _ in 0...InputRouter.longestWord { convert("eo", in: &typist) }
        typist.type(" ")
        XCTAssertEqual(typist.words, [])
    }

    func testWordReplacesTheHangulBeforeTheComposition() {
        var typist = typist(knowing: [hanja("大韓", "대한")])
        typist.type("sk eogks")
        XCTAssertEqual(typist.state.preceding, "대")
        typist.send(trigger)
        XCTAssertEqual(typist.visible, "나 대한", "nothing changes before choosing")
        typist.type("\n")
        XCTAssertEqual(typist.document, "나 大韓")
        convert("als", in: &typist)
        convert("rnr", in: &typist)
        typist.type(" ")
        XCTAssertEqual(typist.words, ["대한민국大韓民國"], "a word can grow")
    }

    func testPrecedingTextIsForgottenWhenTheCursorMayHaveMoved() {
        for key in [" ", "\n", "1", "<<<<"] {
            var typist = typist()
            typist.type("eogks")
            typist.type(key)
            XCTAssertEqual(typist.state.preceding, "", key.debugDescription)
        }
        var typist = typist()
        typist.type("eogks")
        typist.send(.modifiersChanged(keyCode: 55, modifiers: .command))
        XCTAssertEqual(typist.state.preceding, "")
    }
}

final class FrequencyStoreTests: XCTestCase {
    func testWordsAreFoundByTheirWholeReading() {
        let store = FrequencyStore(counts: ["대한大韓": 1, "대한對韓": 3, "대한민국大韓民國": 2, "대大": 9, "한韓": 9])
        XCTAssertEqual(store.words(for: "대한").map(\.character), ["對韓", "大韓"])
        XCTAssertEqual(store.words(for: "대한민국").map(\.character), ["大韓民國"])
        XCTAssertEqual(store.words(for: "한민국"), [])
        XCTAssertEqual(store.words(for: "대"), [])
    }

    func testUsedHanjaComeFirst() {
        var store = FrequencyStore()
        let all = ["韓", "漢", "恨", "限"].map { hanja($0) }
        XCTAssertEqual(store.sorted(all), all)
        store.record(all[2])
        store.record(all[3])
        store.record(all[3])
        XCTAssertEqual(store.sorted(all).map(\.character), ["限", "恨", "韓", "漢"])
        XCTAssertEqual(store.sorted([hanja("洛", "낙"), hanja("限", "낙")]).map(\.character), ["洛", "限"],
                       "counts belong to one reading")
    }
}

final class HanjaDictionaryTests: XCTestCase {
    func testLookup() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("한자 \(UUID().uuidString).db")
        defer { try? FileManager.default.removeItem(at: url) }
        var database: OpaquePointer?
        XCTAssertEqual(sqlite3_open(url.path, &database), SQLITE_OK)
        XCTAssertEqual(sqlite3_exec(database, """
            CREATE TABLE hanja (reading TEXT, rank INTEGER, hanja TEXT, gloss TEXT, PRIMARY KEY (reading, rank)) WITHOUT ROWID;
            INSERT INTO hanja VALUES ('한', 7, '漢', '한수'), ('한', 2, '韓', ''), ('글', 1, '契', '');
            """, nil, nil, nil), SQLITE_OK)
        sqlite3_close(database)

        let dictionary = try XCTUnwrap(HanjaDictionary(url: url))
        XCTAssertEqual(dictionary.candidates(for: "한").map(\.name), ["한", "한수 한"])
        XCTAssertEqual(dictionary.candidates(for: "한").map(\.character), ["韓", "漢"], "the query can be reused")
        XCTAssertEqual(dictionary.candidates(for: "ㅎ"), [])
        XCTAssertNil(HanjaDictionary(url: url.appendingPathExtension("missing")))
    }
}
