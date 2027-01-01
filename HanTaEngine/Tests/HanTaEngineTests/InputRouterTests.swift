import XCTest
@testable import HanTaEngine

final class InputRouterTests: XCTestCase {
    func testLatinModePassesEveryKey() {
        var typist = Typist(state: InputState(mode: .latin))
        typist.type("Hello, <\n")
        typist.press("e", 14, .option)
        XCTAssertEqual(typist.passed, "Hello, <\ne")
        XCTAssertTrue(typist.state.composition.isEmpty)
    }

    func testOtherKeysCommitAndPass() {
        for key in " \n,1" {
            var typist = Typist()
            typist.type("gks")
            typist.type(String(key))
            XCTAssertEqual(typist.document, "한\(key)")
            XCTAssertTrue(typist.state.composition.isEmpty)
        }
    }

    func testShortcutsCommitAndPass() {
        for modifiers in [KeyModifiers.command, .control, .option, [.command, .shift]] {
            var typist = Typist()
            typist.type("gks")
            let result = typist.press("c", 8, modifiers)
            XCTAssertFalse(result.isConsumed)
            XCTAssertEqual(typist.document, "한")
        }
    }

    func testShiftWithoutDoubleConsonantTypesTheBaseJamo() {
        XCTAssertEqual(typed("GKS"), "한")
    }

    func testShiftSpaceSwitches() {
        var typist = Typist()
        typist.type("gks")
        XCTAssertTrue(typist.press(" ", KeyCode.space, .shift).isConsumed)
        XCTAssertEqual(typist.document, "한", "the composition is committed before switching")
        XCTAssertEqual(typist.state.mode, .latin)
        typist.type("a")
        typist.press(" ", KeyCode.space, .shift)
        typist.type("rmf")
        XCTAssertEqual(typist.visible, "한a글")
    }

    func testRightCommandAloneSwitches() {
        var typist = Typist(switchKey: .rightCommand)
        typist.type("gks")
        XCTAssertFalse(typist.send(.modifiersChanged(keyCode: KeyCode.rightCommand, modifiers: .command)).isConsumed)
        XCTAssertFalse(typist.send(.modifiersChanged(keyCode: KeyCode.rightCommand, modifiers: [])).isConsumed)
        XCTAssertEqual(typist.state.mode, .latin)
        XCTAssertEqual(typist.document, "한")
    }

    func testCommandOrControlGoingDownEndsTheComposition() {
        for modifiers in [KeyModifiers.command, .control, [.command, .shift]] {
            var state = InputRouter.handle(.keyDown(keyCode: 5, modifiers: []), state: InputState(), switchKey: .shiftSpace).state
            XCTAssertEqual(state.composition.text, "ㅎ")
            let result = InputRouter.handle(.modifiersChanged(keyCode: 55, modifiers: modifiers), state: state, switchKey: .shiftSpace)
            XCTAssertEqual(result.commit, "ㅎ")
            XCTAssertFalse(result.isConsumed)
            state = result.state
            XCTAssertTrue(state.composition.isEmpty)
        }
    }

    func testRightCommandInAShortcutDoesNotSwitch() {
        var typist = Typist(switchKey: .rightCommand)
        typist.send(.modifiersChanged(keyCode: KeyCode.rightCommand, modifiers: .command))
        typist.press("c", 8, .command)
        typist.send(.modifiersChanged(keyCode: KeyCode.rightCommand, modifiers: []))
        XCTAssertEqual(typist.state.mode, .hangul)

        typist.send(.modifiersChanged(keyCode: KeyCode.rightCommand, modifiers: .command))
        typist.send(.modifiersChanged(keyCode: 56, modifiers: [.command, .shift]))
        typist.send(.modifiersChanged(keyCode: 56, modifiers: .command))
        typist.send(.modifiersChanged(keyCode: KeyCode.rightCommand, modifiers: []))
        XCTAssertEqual(typist.state.mode, .hangul, "another modifier was pressed in between")
    }

    func testUnselectedSwitchKeysDoNothing() {
        var typist = Typist(switchKey: .rightCommand)
        XCTAssertFalse(typist.press(" ", KeyCode.space, .shift).isConsumed)
        XCTAssertEqual(typist.state.mode, .hangul)
        typist.switchKey = .shiftSpace
        typist.send(.modifiersChanged(keyCode: KeyCode.rightCommand, modifiers: .command))
        typist.send(.modifiersChanged(keyCode: KeyCode.rightCommand, modifiers: []))
        XCTAssertEqual(typist.state.mode, .hangul)
    }

    func testFlush() {
        var typist = Typist()
        typist.type("rk")
        let result = InputRouter.flush(typist.state)
        XCTAssertEqual(result.commit, "가")
        XCTAssertTrue(result.state.composition.isEmpty)
        XCTAssertEqual(InputRouter.flush(result.state).commit, "")
    }
}

final class CrashLoopDetectorTests: XCTestCase {
    private let start = Date(timeIntervalSince1970: 1_000_000)

    func testThreeCrashesInAMinuteTrigger() {
        var detector = CrashLoopDetector()
        XCTAssertFalse(detector.recordLaunch(at: start))
        XCTAssertFalse(detector.recordLaunch(at: start + 5))
        XCTAssertFalse(detector.recordLaunch(at: start + 10))
        XCTAssertTrue(detector.recordLaunch(at: start + 15))
        XCTAssertFalse(detector.recordLaunch(at: start + 16), "starts over after triggering")
    }

    func testSlowCrashesAndCleanExitsDoNotTrigger() {
        var slow = CrashLoopDetector()
        for i in 0..<10 { XCTAssertFalse(slow.recordLaunch(at: start + Double(i) * 30)) }
        var clean = CrashLoopDetector()
        for i in 0..<10 {
            XCTAssertFalse(clean.recordLaunch(at: start + Double(i)))
            clean.recordCleanExit()
        }
    }
}
