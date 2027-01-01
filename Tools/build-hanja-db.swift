// Builds hanja_dict.db from the Unihan Database (readings) and Resources/hanja_hun.tsv (glosses).
// Usage: swift Tools/build-hanja-db.swift <hanja_hun.tsv> <output.db> <cache directory>
//
// This is the only place HanTa touches the network, and it runs at build time. The download is pinned by version and
// SHA-256 and kept in the cache directory, so later builds work offline.
import CryptoKit
import Foundation
import SQLite3

let unihanURL = "https://www.unicode.org/Public/18.0.0/ucd/Unihan.zip"
let unihanSHA256 = "4c93ea9c1f636451729a840978f1667a53886af37ba854fdcce109721c63d43e"

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data("error: \(message)\n".utf8))  // Xcode shows lines that start with "error:"
    exit(1)
}

func run(_ tool: String, _ arguments: [String]) -> Data {
    let process = Process()
    let output = Pipe()
    process.executableURL = URL(fileURLWithPath: tool)
    process.arguments = arguments
    process.standardOutput = output
    do { try process.run() } catch { fail("cannot run \(tool): \(error)") }
    let data = output.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()
    guard process.terminationStatus == 0 else { fail("\(tool) failed with status \(process.terminationStatus)") }
    return data
}

func isVerified(_ path: String) -> Bool {
    guard let data = FileManager.default.contents(atPath: path) else { return false }
    return SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined() == unihanSHA256
}

// MARK: Input

let arguments = CommandLine.arguments
guard arguments.count == 4 else { fail("usage: build-hanja-db.swift <hanja_hun.tsv> <output.db> <cache directory>") }
let (glossPath, outputPath, cachePath) = (arguments[1], arguments[2], arguments[3])

let zip = cachePath + "/Unihan-\(unihanSHA256.prefix(12)).zip"
if !isVerified(zip) {
    try? FileManager.default.createDirectory(atPath: cachePath, withIntermediateDirectories: true)
    _ = run("/usr/bin/curl", ["-fsSL", "--retry", "3", "--max-time", "120", "-o", zip, unihanURL])
    guard isVerified(zip) else { fail("the checksum of \(unihanURL) does not match") }
}

/// Values of one Unihan field, keyed by character.
func unihanField(_ field: String, in file: String) -> [(hanja: String, value: String)] {
    String(decoding: run("/usr/bin/unzip", ["-p", zip, file]), as: UTF8.self)
        .split(separator: "\n")
        .compactMap { line in
            let parts = line.split(separator: "\t")
            guard parts.count == 3, parts[1] == field,
                  let scalar = UInt32(parts[0].dropFirst(2), radix: 16).flatMap(UnicodeScalar.init)
            else { return nil }
            return (String(scalar), String(parts[2]))
        }
}

struct Key: Hashable {
    let reading: String
    let hanja: String
}

var glosses: [Key: (text: String, order: Int)] = [:]
guard let glossFile = try? String(contentsOfFile: glossPath, encoding: .utf8) else { fail("cannot read \(glossPath)") }
for (index, line) in glossFile.split(separator: "\n", omittingEmptySubsequences: false).enumerated()
where !line.isEmpty && !line.hasPrefix("#") {
    let parts = line.split(separator: "\t").map(String.init)
    guard parts.count == 3 else { fail("\(glossPath):\(index + 1): expected reading, hanja and gloss") }
    let key = Key(reading: parts[0], hanja: parts[1])
    guard glosses[key] == nil else { fail("\(glossPath):\(index + 1): \(parts[1]) \(parts[0]) is listed twice") }
    glosses[key] = (parts[2], index)
}

// MARK: Merge

/// The reading a syllable has when the initial-sound rule does not apply: 여 -> 녀, 려.
func originalReadings(of reading: String) -> [String] {
    guard let scalar = reading.unicodeScalars.first, reading.unicodeScalars.count == 1 else { return [] }
    let (nieun, rieul, ieung): (UInt32, UInt32, UInt32) = (2, 5, 11)
    let index = scalar.value - 0xAC00
    let originals = [ieung: [nieun, rieul], nieun: [rieul]][index / 588] ?? []
    return originals.compactMap { UnicodeScalar(0xAC00 + $0 * 588 + index % 588).map { String($0) } }
}

struct Entry {
    let key: Key
    let gloss: String
    let tier: Int
    let order: Int
}

var entries: [Entry] = []
for (hanja, value) in unihanField("kHangul", in: "Unihan_Readings.txt") {
    // Compatibility ideographs repeat a character once per reading, and Unicode normalization replaces them.
    guard hanja.precomposedStringWithCanonicalMapping.unicodeScalars.first == hanja.unicodeScalars.first else { continue }
    for item in value.split(separator: " ") {
        let parts = item.split(separator: ":")  // "한:0E": reading, then 0 for KS X 1001 or 1 for KS X 1002
        let key = Key(reading: String(parts[0]), hanja: hanja)
        let codePoint = Int(hanja.unicodeScalars.first!.value)
        if let gloss = glosses[key] {
            entries.append(Entry(key: key, gloss: gloss.text, tier: 0, order: gloss.order))
        } else if let gloss = originalReadings(of: key.reading).lazy
            .compactMap({ glosses[Key(reading: $0, hanja: hanja)] }).first {
            entries.append(Entry(key: key, gloss: gloss.text, tier: 1, order: gloss.order))
        } else {
            let isCommon = parts.count > 1 && parts[1].hasPrefix("0")
            entries.append(Entry(key: key, gloss: "", tier: isCommon ? 2 : 3, order: codePoint))
        }
    }
}

let keys = Set(entries.map(\.key))
for key in glosses.keys where !keys.contains(key) { fail("\(key.hanja) has no reading \(key.reading) in Unihan") }
let glossed = Set(glosses.keys.map(\.hanja))
let education = unihanField("kKoreanEducationHanja", in: "Unihan_OtherMappings.txt").map(\.hanja)
let missing = education.filter { !glossed.contains($0) }
guard education.count == 1800, missing.isEmpty else { fail("education Hanja without a gloss: \(missing.joined())") }

// MARK: Output

let temporaryPath = outputPath + ".tmp"
try? FileManager.default.removeItem(atPath: temporaryPath)
var database: OpaquePointer?
func check(_ status: Int32) {
    guard [SQLITE_OK, SQLITE_ROW, SQLITE_DONE].contains(status) else { fail(String(cString: sqlite3_errmsg(database))) }
}
check(sqlite3_open(temporaryPath, &database))
check(sqlite3_exec(database, """
    BEGIN;
    CREATE TABLE hanja (reading TEXT, rank INTEGER, hanja TEXT, gloss TEXT, PRIMARY KEY (reading, rank)) WITHOUT ROWID;
    """, nil, nil, nil))
var insert: OpaquePointer?
check(sqlite3_prepare_v2(database, "INSERT INTO hanja VALUES (?, ?, ?, ?)", -1, &insert, nil))
let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
entries.sort { ($0.tier, $0.order, $0.key.hanja) < ($1.tier, $1.order, $1.key.hanja) }
for (rank, entry) in entries.enumerated() {
    sqlite3_bind_text(insert, 1, entry.key.reading, -1, transient)
    sqlite3_bind_int(insert, 2, Int32(rank))
    sqlite3_bind_text(insert, 3, entry.key.hanja, -1, transient)
    sqlite3_bind_text(insert, 4, entry.gloss, -1, transient)
    check(sqlite3_step(insert))
    check(sqlite3_reset(insert))
}
sqlite3_finalize(insert)
check(sqlite3_exec(database, "COMMIT", nil, nil, nil))
check(sqlite3_close(database))
guard rename(temporaryPath, outputPath) == 0 else { fail("cannot write \(outputPath)") }
print("\(entries.count) readings of \(Set(entries.map(\.key.hanja)).count) Hanja, \(glosses.count) glosses")
