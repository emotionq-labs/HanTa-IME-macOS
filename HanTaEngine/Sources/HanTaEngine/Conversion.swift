/// The open candidate list for the syllable being composed. `candidates` is never empty.
public struct Conversion: Equatable, Sendable {
    /// One page is what the keys 1 to 9 can pick.
    public static let pageSize = 9

    public let candidates: [Hanja]
    public private(set) var selected = 0

    init?(candidates: [Hanja]) {
        guard !candidates.isEmpty else { return nil }
        self.candidates = candidates
    }

    public var page: Int { selected / Self.pageSize }
    public var pageCount: Int { (candidates.count + Self.pageSize - 1) / Self.pageSize }
    public var pageRange: Range<Int> {
        page * Self.pageSize..<min((page + 1) * Self.pageSize, candidates.count)
    }

    /// Moves the selection by rows, wrapping around at both ends.
    mutating func move(by offset: Int) {
        selected = (selected + offset + candidates.count) % candidates.count
    }

    /// Goes to the first candidate of another page, wrapping around at both ends.
    mutating func turnPage(by offset: Int) {
        selected = (page + offset + pageCount) % pageCount * Self.pageSize
    }
}
