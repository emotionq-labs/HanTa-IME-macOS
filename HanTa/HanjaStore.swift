import Foundation
import HanTaEngine
import os

/// The bundled dictionary, sorted by what this person uses. The record stays in the app's own preferences.
final class HanjaStore {
    static let shared = HanjaStore(
        dictionary: Bundle(for: HanjaStore.self).url(forResource: "hanja_dict", withExtension: "db").flatMap(HanjaDictionary.init),
        defaults: .standard)

    private let dictionary: HanjaDictionary?
    private let defaults: UserDefaults

    init(dictionary: HanjaDictionary?, defaults: UserDefaults) {
        self.dictionary = dictionary
        self.defaults = defaults
        if dictionary == nil { Logger.hanta.fault("the Hanja dictionary could not be opened") }
    }

    func candidates(for reading: String) -> [Hanja] {
        let candidates = dictionary?.candidates(for: reading) ?? []
        return learns ? frequency.sorted(candidates) : candidates
    }

    func record(_ hanja: Hanja) {
        guard learns else { return }
        var frequency = frequency
        frequency.record(hanja)
        defaults.set(frequency.counts, forKey: Preference.hanjaCounts)
    }

    func forgetAll() { defaults.removeObject(forKey: Preference.hanjaCounts) }

    private var learns: Bool { defaults.isOnByDefault(Preference.learnsHanja) }

    private var frequency: FrequencyStore {
        FrequencyStore(counts: defaults.dictionary(forKey: Preference.hanjaCounts) as? [String: Int] ?? [:])
    }
}
