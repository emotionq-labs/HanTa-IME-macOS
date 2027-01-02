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

    /// Remembered words that end with the syllable come first, the longest on top.
    func candidates(for syllable: String, after preceding: String = "") -> [Hanja] {
        let candidates = dictionary?.candidates(for: syllable) ?? []
        guard learns else { return candidates }
        let frequency = frequency
        let words = preceding.indices.flatMap { frequency.words(for: preceding[$0...] + syllable) }
        return words + frequency.sorted(candidates)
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
