/// How often each Hanja and each word was chosen, so that the ones a person uses come first. The app keeps it on the device.
public struct FrequencyStore: Equatable, Sendable {
    /// Keyed by reading and Hanja, such as "한韓" or "한자漢字". A word has as many syllables as Hanja.
    public private(set) var counts: [String: Int]

    public init(counts: [String: Int] = [:]) { self.counts = counts }

    public mutating func record(_ hanja: Hanja) {
        counts[Self.key(hanja), default: 0] += 1
    }

    /// Most used first. Hanja used equally often keep their dictionary order.
    public func sorted(_ candidates: [Hanja]) -> [Hanja] {
        candidates.enumerated()
            .map { (count: counts[Self.key($1)] ?? 0, index: $0, hanja: $1) }
            .sorted { ($1.count, $0.index) < ($0.count, $1.index) }
            .map(\.hanja)
    }

    /// Remembered words with exactly this reading, most used first. Empty for a single syllable.
    public func words(for reading: String) -> [Hanja] {
        guard reading.count > 1 else { return [] }
        return counts
            .filter { $0.key.count == reading.count * 2 && $0.key.hasPrefix(reading) }
            .sorted { ($1.value, $0.key) < ($0.value, $1.key) }
            .map { Hanja(character: String($0.key.dropFirst(reading.count)), reading: reading, gloss: "") }
    }

    private static func key(_ hanja: Hanja) -> String { hanja.reading + hanja.character }
}
