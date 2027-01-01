/// How often each Hanja was chosen, so that the ones a person uses come first. The app keeps it on the device.
public struct FrequencyStore: Equatable, Sendable {
    /// Keyed by reading and character, such as "한韓".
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

    private static func key(_ hanja: Hanja) -> String { hanja.reading + hanja.character }
}
