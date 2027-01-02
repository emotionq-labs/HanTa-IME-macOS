import Foundation
import SQLite3

/// A Hanja, or a remembered word of several, with the reading it was looked up by.
public struct Hanja: Equatable, Sendable {
    public let character: String
    public let reading: String
    /// The Korean meaning, or an empty string when none has been written yet.
    public let gloss: String

    public init(character: String, reading: String, gloss: String) {
        self.character = character
        self.reading = reading
        self.gloss = gloss
    }

    /// How Koreans name the character: "한수 한", or only the reading.
    public var name: String { gloss.isEmpty ? reading : "\(gloss) \(reading)" }
}

/// Read-only access to `hanja_dict.db`, which `Tools/build-hanja-db.swift` generates.
public final class HanjaDictionary {
    private var database: OpaquePointer?
    private var query: OpaquePointer?

    public init?(url: URL) {
        // "immutable" keeps SQLite from looking for journal files, which it could not create inside the app bundle.
        let flags = SQLITE_OPEN_READONLY | SQLITE_OPEN_URI
        let sql = "SELECT hanja, gloss FROM hanja WHERE reading = ? ORDER BY rank"
        guard sqlite3_open_v2(url.absoluteString + "?immutable=1", &database, flags, nil) == SQLITE_OK,
              sqlite3_prepare_v2(database, sql, -1, &query, nil) == SQLITE_OK
        else {
            sqlite3_close(database)
            return nil
        }
    }

    deinit {
        sqlite3_finalize(query)
        sqlite3_close(database)
    }

    /// Hanja with the given one-syllable reading, most common first.
    public func candidates(for reading: String) -> [Hanja] {
        defer { sqlite3_reset(query) }
        let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
        sqlite3_bind_text(query, 1, reading, -1, transient)
        var result: [Hanja] = []
        while sqlite3_step(query) == SQLITE_ROW {
            guard let character = sqlite3_column_text(query, 0), let gloss = sqlite3_column_text(query, 1) else { continue }
            result.append(Hanja(
                character: String(cString: character), reading: reading, gloss: String(cString: gloss)))
        }
        return result
    }
}
