import Carbon.HIToolbox
import XCTest

final class DeadKeysTests: XCTestCase {
    private static let abc = "com.apple.keylayout.ABC"

    static var isCurrentLayoutABC: Bool {
        let source = TISCopyCurrentKeyboardLayoutInputSource().takeRetainedValue()
        guard let id = TISGetInputSourceProperty(source, kTISPropertyInputSourceID) else { return false }
        return [abc, "com.apple.keylayout.US"].contains(Unmanaged<CFString>.fromOpaque(id).takeUnretainedValue() as String)
    }

    private var keys = DeadKeys()
    private var layout = Data()

    override func setUpWithError() throws {
        let filter = [kTISPropertyInputSourceID: Self.abc] as CFDictionary
        let sources = TISCreateInputSourceList(filter, true).takeRetainedValue() as? [TISInputSource]
        layout = try XCTUnwrap(sources?.first.flatMap(DeadKeys.layoutData))
    }

    private func press(_ keyCode: Int, option: Bool = false, shift: Bool = false) -> DeadKeys.Outcome {
        keys.handle(keyCode: UInt16(keyCode), shift: shift, option: option, capsLock: false, layout: layout)
    }

    func testOrdinaryKeysPass() {
        XCTAssertEqual(press(kVK_ANSI_N), .pass)
        XCTAssertEqual(press(kVK_ANSI_G, option: true), .pass)
        XCTAssertEqual(press(kVK_Return), .pass)
        XCTAssertEqual(press(kVK_Delete), .pass)
    }

    func testAccentJoinsTheNextLetter() {
        XCTAssertEqual(press(kVK_ANSI_E, option: true), .wait(accent: "´"))
        XCTAssertEqual(press(kVK_ANSI_E), .insert("é"))
        XCTAssertEqual(press(kVK_ANSI_E), .pass)
        _ = press(kVK_ANSI_U, option: true)
        XCTAssertEqual(press(kVK_ANSI_U, shift: true), .insert("Ü"))
    }

    func testAccentAloneIsNotLost() {
        _ = press(kVK_ANSI_N, option: true)
        XCTAssertEqual(press(kVK_Space), .insert("˜"))
        _ = press(kVK_ANSI_N, option: true)
        XCTAssertEqual(press(kVK_ANSI_X), .insert("˜x"))
        _ = press(kVK_ANSI_N, option: true)
        XCTAssertEqual(press(kVK_Return), .insertAndPass("˜"))
        _ = press(kVK_ANSI_N, option: true)
        XCTAssertEqual(press(kVK_Delete), .cancel)
        XCTAssertEqual(press(kVK_ANSI_N), .pass)
    }
}
