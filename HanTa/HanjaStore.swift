import Foundation
import HanTaEngine
import os

/// The bundled dictionary, sorted by what this person uses. The record stays in the app's own preferences.
final class HanjaStore {
    static let shared = HanjaStore(
        dictionary: Bundle.main.url(forResource: "hanja_dict", withExtension: "db").flatMap(HanjaDictionary.init),
        defaults: .standard)

    private static let countsKey = "HanTaHanjaCounts"

    private let dictionary: HanjaDictionary?
    private let defaults: UserDefaults

    init(dictionary: HanjaDictionary?, defaults: UserDefaults) {
        self.dictionary = dictionary
        self.defaults = defaults
        if dictionary == nil { Logger.hanta.fault("the Hanja dictionary could not be opened") }
    }

    func candidates(for reading: String) -> [Hanja] {
        frequency.sorted(dictionary?.candidates(for: reading) ?? [])
    }

    func record(_ hanja: Hanja) {
        var frequency = frequency
        frequency.record(hanja)
        defaults.set(frequency.counts, forKey: Self.countsKey)
    }

    private var frequency: FrequencyStore {
        FrequencyStore(counts: defaults.dictionary(forKey: Self.countsKey) as? [String: Int] ?? [:])
    }
}
