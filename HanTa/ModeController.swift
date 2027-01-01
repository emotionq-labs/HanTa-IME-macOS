import Foundation
import HanTaEngine

/// The Hangul/Latin mode, shared by every app, and the key that switches it.
final class ModeController {
    static let shared = ModeController(defaults: .standard)

    private static let switchKeyKey = "HanTaSwitchKey"

    private let defaults: UserDefaults

    var mode = InputMode.hangul

    init(defaults: UserDefaults) { self.defaults = defaults }

    var switchKey: SwitchKey {
        defaults.string(forKey: Self.switchKeyKey).flatMap(SwitchKey.init) ?? .shiftSpace
    }
}
