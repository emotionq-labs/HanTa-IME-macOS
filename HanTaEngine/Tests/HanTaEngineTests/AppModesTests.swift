import HanTaEngine
import XCTest

final class AppModesTests: XCTestCase {
    func testEachAppGetsItsLastModeBack() {
        var apps = AppModes()
        apps.record(.hangul, for: "messages")
        apps.record(.latin, for: "terminal")
        XCTAssertEqual(apps.mode(for: "messages", current: .latin), .hangul)
        XCTAssertEqual(apps.mode(for: "terminal", current: .hangul), .latin)
        apps.record(.hangul, for: "terminal")
        XCTAssertEqual(apps.mode(for: "terminal", current: .latin), .hangul)
    }

    func testUnknownAndForgottenAppsKeepTheCurrentMode() {
        var apps = AppModes(modes: ["terminal": .latin])
        XCTAssertEqual(apps.mode(for: "pages", current: .hangul), .hangul)
        XCTAssertEqual(apps.mode(for: "pages", current: .latin), .latin)
        apps.forget("terminal")
        XCTAssertEqual(apps.mode(for: "terminal", current: .hangul), .hangul)
        XCTAssertEqual(apps.modes, [:])
    }
}
