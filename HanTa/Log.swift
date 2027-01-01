import os

extension Logger {
    /// Never log what the user types.
    static let hanta = Logger(subsystem: "io.github.emotionq.HanTa", category: "app")
}
