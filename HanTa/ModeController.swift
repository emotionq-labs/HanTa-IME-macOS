import Foundation
import HanTaEngine

/// The Hangul/Latin mode, the key that switches it, and the last mode of each app.
final class ModeController {
    static let shared = ModeController(defaults: .standard)

    private let defaults: UserDefaults

    private(set) var mode = InputMode.hangul
    private(set) var apps: AppModes {
        didSet {
            guard apps != oldValue else { return }
            defaults.set(apps.modes.mapValues(\.rawValue), forKey: Preference.appModes)
        }
    }

    init(defaults: UserDefaults) {
        self.defaults = defaults
        let stored = defaults.dictionary(forKey: Preference.appModes) as? [String: String] ?? [:]
        apps = AppModes(modes: stored.compactMapValues(InputMode.init))
    }

    var switchKey: SwitchKey {
        defaults.string(forKey: Preference.switchKey).flatMap(SwitchKey.init) ?? .shiftSpace
    }

    /// Call this when the person moves to another app. Returns true when that changed the mode.
    func enter(_ app: String?) -> Bool {
        guard let app, remembersApps else { return false }
        let previous = mode
        mode = apps.mode(for: app, current: mode)
        return mode != previous
    }

    /// Call this when something is typed or the mode is switched in `app`.
    func use(_ mode: InputMode, in app: String?) {
        self.mode = mode
        if let app, remembersApps { apps.record(mode, for: app) }
    }

    func forget(_ app: String) { apps.forget(app) }
    func forgetAllApps() { apps = AppModes() }

    private var remembersApps: Bool { defaults.isOnByDefault(Preference.remembersAppModes) }
}
