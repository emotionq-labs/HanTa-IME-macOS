import Foundation
import XCTest

final class SafetyValveTests: XCTestCase {
    private let suite = "io.github.emotionq.HanTaTests.SafetyValve"
    private lazy var defaults = UserDefaults(suiteName: suite)!

    override func setUp() { defaults.removePersistentDomain(forName: suite) }
    override func tearDown() { defaults.removePersistentDomain(forName: suite) }

    /// Three launches crash, and the fourth comes up in safe mode.
    func testOnlyTheLaunchThatTurnsSafeModeOnIsReported() {
        let valve = SafetyValve(defaults: defaults), start = Date(timeIntervalSince1970: 1000)
        XCTAssertEqual((0..<4).map { valve.recordLaunch(at: start + Double($0)) }, [false, false, false, true])
        XCTAssertTrue(valve.isOn)
        valve.toggle()
        XCTAssertFalse(valve.isOn)
    }

    func testCleanExitsNeverTurnSafeModeOn() {
        let valve = SafetyValve(defaults: defaults), start = Date(timeIntervalSince1970: 1000)
        for second in 0..<5 {
            XCTAssertFalse(valve.recordLaunch(at: start + Double(second)))
            valve.recordCleanExit()
        }
        XCTAssertFalse(valve.isOn)
    }
}
