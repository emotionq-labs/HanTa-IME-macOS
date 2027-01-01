import Foundation

/// Spots an input method that keeps crashing, so that it can come back in safe mode instead of blocking all typing.
///
/// Every launch is recorded and a clean exit removes its record, so the records left over are launches that crashed.
public struct CrashLoopDetector: Equatable, Sendable {
    public static let window: TimeInterval = 60
    public static let limit = 3

    public private(set) var launches: [Date]

    public init(launches: [Date] = []) { self.launches = launches }

    /// Records a launch. Returns true when the previous launches form a crash loop; the records are then cleared, so that
    /// turning safe mode off gives HanTa a fresh start.
    public mutating func recordLaunch(at now: Date) -> Bool {
        launches.removeAll { now.timeIntervalSince($0) > Self.window || $0 > now }
        if launches.count >= Self.limit {
            launches = []
            return true
        }
        launches.append(now)
        return false
    }

    public mutating func recordCleanExit() {
        _ = launches.popLast()
    }
}
