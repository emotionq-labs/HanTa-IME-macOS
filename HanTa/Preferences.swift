import Foundation

/// Keys of everything the settings window can change. All of it stays in the app's own `UserDefaults`.
enum Preference {
    static let switchKey = "HanTaSwitchKey"
    static let showsModeIndicator = "HanTaShowsModeIndicator"
    static let safeMode = "HanTaSafeMode"
    static let remembersAppModes = "HanTaRemembersAppModes"
    static let appModes = "HanTaAppModes"
    static let learnsHanja = "HanTaLearnsHanja"
    static let hanjaCounts = "HanTaHanjaCounts"
}

extension UserDefaults {
    /// For settings that are on until someone turns them off.
    func isOnByDefault(_ key: String) -> Bool { object(forKey: key) == nil || bool(forKey: key) }
}

/// The language of HanTa's own windows and menu, which has nothing to do with the language being typed.
enum AppLanguage {
    private static let key = "AppleLanguages"

    /// Every language in the bundle, so adding a translation needs no change here.
    static var available: [String] {
        Bundle.main.localizations.filter { $0 != "Base" }.sorted { name(of: $0) < name(of: $1) }
    }

    /// Written in the language itself, so that it can be found from a screen nobody can read.
    static func name(of code: String) -> String {
        Locale(identifier: code).localizedString(forIdentifier: code) ?? code
    }

    /// Nil means that HanTa follows macOS. Takes effect at the next launch.
    static var chosen: String? {
        get {
            // `UserDefaults.array(forKey:)` would also find the system-wide list.
            guard let id = Bundle.main.bundleIdentifier,
                  let languages = UserDefaults.standard.persistentDomain(forName: id)?[key] as? [String]
            else { return nil }
            return Bundle.preferredLocalizations(from: available, forPreferences: languages).first
        }
        set {
            if let newValue {
                UserDefaults.standard.set([newValue], forKey: key)
            } else {
                UserDefaults.standard.removeObject(forKey: key)
            }
        }
    }
}
