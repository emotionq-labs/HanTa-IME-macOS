import Foundation
import HanTaEngine
import os

/// Safe mode passes every key through untouched, so that a bug in HanTa can never block typing.
///
/// From a terminal: `defaults write io.github.emotionq.inputmethod.HanTa HanTaSafeMode -bool YES && killall HanTa`
final class SafetyValve {
    static let shared = SafetyValve(defaults: .standard)

    private static let launchesKey = "HanTaUncleanLaunches"

    private let defaults: UserDefaults

    init(defaults: UserDefaults) { self.defaults = defaults }

    var isOn: Bool { defaults.bool(forKey: Preference.safeMode) }

    func toggle() { defaults.set(!isOn, forKey: Preference.safeMode) }

    /// Returns true when HanTa kept crashing and this launch turned safe mode on.
    func recordLaunch(at now: Date = Date()) -> Bool {
        var detector = storedDetector()
        let isCrashLoop = detector.recordLaunch(at: now)
        if isCrashLoop {
            defaults.set(true, forKey: Preference.safeMode)
            Logger.hanta.error("HanTa kept crashing, so safe mode is now on")
        }
        store(detector)
        return isCrashLoop
    }

    func recordCleanExit() {
        var detector = storedDetector()
        detector.recordCleanExit()
        store(detector)
    }

    private func storedDetector() -> CrashLoopDetector {
        CrashLoopDetector(launches: defaults.array(forKey: Self.launchesKey) as? [Date] ?? [])
    }

    private func store(_ detector: CrashLoopDetector) {
        defaults.set(detector.launches, forKey: Self.launchesKey)
    }
}
