import AppKit
import HanTaEngine
import InputMethodKit
import XCTest

/// Types into a `FakeApp` through the real controller. The key rules themselves are tested in `HanTaEngine`; these tests
/// are about text that gets lost, doubled or left behind between HanTa and an app.
final class InputControllerTests: XCTestCase {
    // InputMethodKit accepts one server per process, and not the name of the installed HanTa.
    private static let server = IMKServer(
        name: "io.github.emotionq.HanTaTests_Connection", bundleIdentifier: "io.github.emotionq.HanTaTests")

    private static let keyCodes: [Character: UInt16] = [
        "a": 0, "s": 1, "d": 2, "f": 3, "h": 4, "g": 5, "c": 8, "r": 15, "l": 37, "k": 40, "m": 46, " ": 49,
    ]
    private static let digit2: UInt16 = 19, returnKey: UInt16 = 36, delete: UInt16 = 51, escape: UInt16 = 53, keyN: UInt16 = 45

    private let defaults = UserDefaults.standard
    private var app: FakeApp!
    private var controller: HanTaInputController!

    override func setUpWithError() throws {
        _ = NSApplication.shared
        resetSettings()
        app = FakeApp()
        controller = try XCTUnwrap(HanTaInputController(server: Self.server, delegate: nil, client: nil))
        ModeController.shared.use(.hangul, in: nil)
        controller.activateServer(app)
    }

    override func tearDown() {
        controller.deactivateServer(app)
        resetSettings()
    }

    private func resetSettings() {
        ModeController.shared.forgetAllApps()
        for key in [
            Preference.appModes, Preference.hanjaCounts, Preference.learnsHanja, Preference.remembersAppModes,
            Preference.safeMode, Preference.switchKey,
        ] { defaults.removeObject(forKey: key) }
    }

    @discardableResult
    private func press(_ keyCode: UInt16, _ flags: NSEvent.ModifierFlags = [], characters: String = "") -> Bool {
        let event = NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: flags, timestamp: 0, windowNumber: 0, context: nil,
            characters: characters, charactersIgnoringModifiers: characters, isARepeat: false, keyCode: keyCode)!
        return controller.handle(event, client: app)
    }

    /// Like an app, adds the character itself when HanTa passes the key through.
    private func type(_ keys: String, _ flags: NSEvent.ModifierFlags = []) {
        for key in keys where !press(Self.keyCodes[key]!, flags, characters: String(key)) && !flags.contains(.command) {
            app.text.append(key)
        }
    }

    private func holdModifiers(_ flags: NSEvent.ModifierFlags) {
        let event = NSEvent.keyEvent(
            with: .flagsChanged, location: .zero, modifierFlags: flags, timestamp: 0, windowNumber: 0, context: nil,
            characters: "", charactersIgnoringModifiers: "", isARepeat: false, keyCode: 55)!
        XCTAssertFalse(controller.handle(event, client: app))
    }

    private func move(to id: String) {
        controller.deactivateServer(app)
        app.id = id
        app.text = ""
        controller.activateServer(app)
    }

    private var openLists: [NSWindow] { NSApp.windows.filter { $0.isVisible && $0.contentView is CandidateView } }

    // MARK: Hangul and Latin

    func testComposesWithMarkedText() {
        type("gksrmf")
        XCTAssertEqual(app.text, "한")
        XCTAssertEqual(app.marked, "글")
        for _ in 1...3 { XCTAssertTrue(press(Self.delete)) }
        XCTAssertEqual(app.visible, "한")
        XCTAssertFalse(press(Self.delete), "nothing is being composed, so the app deletes")
    }

    func testSpaceAndShortcutsCommitFirst() {
        type("rk sk")
        type("c", .command)
        XCTAssertEqual(app.text, "가 나")
        XCTAssertEqual(app.marked, "")
    }

    func testLosingFocusCommitsOnce() {
        type("rk")
        controller.commitComposition(app)
        controller.commitComposition(app)
        controller.deactivateServer(app)
        XCTAssertEqual(app.visible, "가")
        type("sk")
        controller.deactivateServer(app)
        XCTAssertEqual(app.visible, "가나")
    }

    func testSwitchingCommitsAndPassesLatinKeys() {
        type("rk")
        type(" ", .shift)
        type("ad")
        type(" ", .shift)
        type("gks")
        XCTAssertEqual(app.visible, "가ad한")
    }

    func testEditsOnlyAtTheCursor() {
        type("gksrmf ")
        XCTAssertFalse(app.replacementRanges.isEmpty)
        XCTAssertTrue(app.replacementRanges.allSatisfy { $0.location == NSNotFound })
    }

    func testSafeModeCommitsThenPassesEverything() {
        type("rk")
        defaults.set(true, forKey: Preference.safeMode)
        type("rk")
        XCTAssertEqual(app.text, "가rk")
    }

    /// Xcode runs Command+A from its menu and never says that the composition ended.
    func testHoldingCommandOrControlCommits() {
        for flags in [NSEvent.ModifierFlags.command, .control] {
            app.text = ""
            type("gks")
            holdModifiers(flags)
            XCTAssertEqual(app.text, "한")
            XCTAssertEqual(app.marked, "")
        }
        type("gks")
        holdModifiers(.option)
        XCTAssertEqual(app.marked, "한", "Option is on its way to Option+Return")
    }

    func testClickCommitsBeforeTheAppMovesTheCursor() {
        type("gks")
        let click = NSEvent.mouseEvent(
            with: .leftMouseDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil,
            eventNumber: 0, clickCount: 1, pressure: 1)!
        XCTAssertNotEqual(controller.recognizedEvents(app) & Int(NSEvent.EventTypeMask.leftMouseDown.rawValue), 0)
        XCTAssertFalse(controller.handle(click, client: app))
        XCTAssertEqual(app.text, "한")
        XCTAssertEqual(app.marked, "")
    }

    // MARK: Accents

    func testAccentIsShownAndThenCombined() throws {
        try XCTSkipUnless(DeadKeysTests.isCurrentLayoutABC, "the keyboard layout of this Mac has other dead keys")
        type(" ", .shift)
        XCTAssertTrue(press(Self.keyN, .option))
        XCTAssertEqual(app.marked, "˜")
        XCTAssertTrue(press(Self.keyN))
        XCTAssertEqual(app.text, "ñ")
        XCTAssertFalse(press(Self.keyN), "an ordinary key goes to the app")

        press(Self.keyN, .option)
        controller.deactivateServer(app)
        XCTAssertEqual(app.visible, "ñ˜")
        press(Self.keyN, .option)
        type(" ", .shift)
        type("rk")
        XCTAssertEqual(app.visible, "ñ˜˜가")
    }

    // MARK: Hanja

    func testChoosesHanjaAndPutsItFirstNextTime() {
        type("gks")
        XCTAssertTrue(press(Self.returnKey, .option))
        XCTAssertEqual(openLists.count, 1)
        XCTAssertEqual(app.visible, "한")
        press(Self.digit2)
        XCTAssertEqual(app.visible, "漢")
        XCTAssertEqual(openLists.count, 0)

        type("gks")
        press(Self.returnKey, .option)
        press(Self.returnKey)
        XCTAssertEqual(app.visible, "漢漢")
    }

    /// Converts 가 and 한 one after the other, which makes them a word. Returns it.
    private func learnWord() -> String {
        for keys in ["rk", "gks"] {
            type(keys)
            press(Self.returnKey, .option)
            press(Self.returnKey)
        }
        controller.commitComposition(app)
        defer { app.text = "" }
        return app.text
    }

    func testRemembersAWordAndReplacesItsHangul() {
        let word = learnWord()
        XCTAssertEqual(word.count, 2)
        type("sk rkgks")
        press(Self.returnKey, .option)
        XCTAssertEqual(app.visible, "나 가한")
        press(Self.returnKey)
        XCTAssertEqual(app.visible, "나 가한", "Chrome mixes up the order if this happens while it handles the key")
        finishKey()
        XCTAssertEqual(app.visible, "나 " + word)
    }

    func testReplacesTheWordBeforeTheNextKeyOrLosingFocus() {
        let word = learnWord()
        type("rkgks")
        press(Self.returnKey, .option)
        press(Self.returnKey)
        type("sk")
        XCTAssertEqual(app.visible, word + "나")
        controller.commitComposition(app)
        app.text = ""
        type("rkgks")
        press(Self.returnKey, .option)
        press(Self.returnKey)
        controller.deactivateServer(app)
        XCTAssertEqual(app.visible, word)
        finishKey()
        XCTAssertEqual(app.visible, word, "only once")
    }

    /// What HanTa put off until the app is done with the key.
    private func finishKey() { RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.05)) }

    func testOffersNoWordWhenTheAppDoesNotConfirmTheText() {
        let word = learnWord()
        app.isReadable = false
        type("rkgks")
        press(Self.returnKey, .option)
        press(Self.returnKey)
        XCTAssertEqual(app.text, "가" + String(word.last!))

        app.isReadable = true
        app.text = ""
        type("rkgks")
        app.text = "나"
        press(Self.returnKey, .option)
        press(Self.returnKey)
        XCTAssertEqual(app.text, "나" + String(word.last!), "other text must never be replaced")
    }

    func testKeepsTheHangulWhenTheTextChangesWhileTheListIsOpen() {
        _ = learnWord()
        type("rkgks")
        press(Self.returnKey, .option)
        app.text = "나"
        press(Self.returnKey)
        finishKey()
        XCTAssertEqual(app.visible, "나한")
        XCTAssertEqual(openLists.count, 0)
    }

    func testClosingTheListKeepsTheSyllable() {
        type("gks")
        press(Self.returnKey, .option)
        press(Self.escape)
        XCTAssertEqual(app.marked, "한")
        press(Self.returnKey, .option)
        controller.deactivateServer(app)
        XCTAssertEqual(app.text, "한")
        XCTAssertEqual(openLists.count, 0)
    }

    func testHanjaRecordCanBeTurnedOffAndDeleted() throws {
        let hanja = try XCTUnwrap(HanjaStore.shared.candidates(for: "한").last)
        defaults.set(false, forKey: Preference.learnsHanja)
        HanjaStore.shared.record(hanja)
        XCTAssertNil(defaults.object(forKey: Preference.hanjaCounts))
        defaults.removeObject(forKey: Preference.learnsHanja)
        HanjaStore.shared.record(hanja)
        XCTAssertEqual(HanjaStore.shared.candidates(for: "한").first, hanja)
        HanjaStore.shared.forgetAll()
        XCTAssertNotEqual(HanjaStore.shared.candidates(for: "한").first, hanja)
    }

    // MARK: Per-app modes

    func testEachAppGetsItsModeBack() {
        move(to: "chat")
        type("rk")
        move(to: "visited")
        move(to: "terminal")
        type(" ", .shift)
        type("ad")
        XCTAssertEqual(ModeController(defaults: defaults).apps.modes, ["chat": .hangul, "terminal": .latin])
        move(to: "chat")
        type("rk")
        XCTAssertEqual(app.visible, "가")
        move(to: "terminal")
        type("rk")
        XCTAssertEqual(app.visible, "rk")
    }

    func testAppsShareOneModeWhenTurnedOff() {
        move(to: "chat")
        type("rk")
        defaults.set(false, forKey: Preference.remembersAppModes)
        type(" ", .shift)
        move(to: "terminal")
        move(to: "chat")
        type("rk")
        XCTAssertEqual(app.visible, "rk")
    }

    // MARK: Input menu

    private func clickMenu(_ index: Int) {
        let item = controller.menu().items[index]
        _ = controller.perform(item.action!, with: item)
    }

    func testMenuSwitchesModeAndSafeMode() {
        clickMenu(1)
        XCTAssertEqual(controller.menu().items.map(\.state), [.off, .on, .off, .off, .off, .off, .off])
        type("rk")
        clickMenu(0)
        type("rk")
        XCTAssertEqual(app.visible, "rk가")
        controller.commitComposition(app)

        clickMenu(3)
        XCTAssertEqual(controller.menu().items[3].state, .on)
        XCTAssertFalse(controller.menu().items[0].isEnabled)
        type("rk")
        clickMenu(3)
        type("rk")
        XCTAssertEqual(app.visible, "rk가rk가")
    }
}
