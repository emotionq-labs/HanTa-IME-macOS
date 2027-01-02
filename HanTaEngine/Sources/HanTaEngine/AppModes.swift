/// The last mode used in each app, by bundle ID, so that a terminal can stay in Latin while a messenger stays in Hangul.
public struct AppModes: Equatable, Sendable {
    public private(set) var modes: [String: InputMode]

    public init(modes: [String: InputMode] = [:]) { self.modes = modes }

    /// The mode to use when the person moves to `app`. An app without a record keeps the mode they came with.
    public func mode(for app: String, current: InputMode) -> InputMode { modes[app] ?? current }

    /// Call this when something is typed, not when an app is merely visited, so that only apps used for typing are kept.
    public mutating func record(_ mode: InputMode, for app: String) { modes[app] = mode }

    public mutating func forget(_ app: String) { modes[app] = nil }
}
