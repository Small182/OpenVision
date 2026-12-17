import Foundation
import SQLite3

// Used only for TTS, never for stored or displayed chat messages.
enum RayUkrainianStress {
    private static let regex = try! NSRegularExpression(pattern: #"[А-Яа-яІіЇїЄєҐґ\u0301]+(?:['’ʼ-][А-Яа-яІіЇїЄєҐґ\u0301]+)*"#)
    static var dictionaryURL: URL? {
        Bundle.main.url(forResource: "uk-stress", withExtension: "sqlite") ?? Bundle.main.url(forResource: "uk-stress", withExtension: "sqlite", subdirectory: "StressData")
    }
    static var isDictionaryReady: Bool { dictionaryURL != nil }
    static func apply(_ text: String) -> String {
        guard UserDefaults.standard.object(forKey: "raySpeechStress") as? Bool ?? true,
              let url = dictionaryURL else { NSLog("[TTS] Ukrainian stress dictionary unavailable"); return text }
        var database: OpaquePointer?
        guard sqlite3_open_v2(url.path, &database, SQLITE_OPEN_READONLY, nil) == SQLITE_OK, let db = database else {
            if let database { sqlite3_close(database) }
            return text
        }
        defer { sqlite3_close(db) }
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, "SELECT pos FROM stress WHERE word = ?", -1, &statement, nil) == SQLITE_OK, let stmt = statement else { return text }
        defer { sqlite3_finalize(stmt) }
        let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
        var result = text
        for match in regex.matches(in: text, range: NSRange(text.startIndex..., in: text)).reversed() {
            guard let source = Range(match.range, in: text), let target = Range(match.range, in: result) else { continue }
            let word = String(text[source])
            if word.unicodeScalars.contains(where: { $0.value == 0x301 }) { continue }
            // Do not touch words already marked by the caller.
            if source.upperBound < text.endIndex && text[source.upperBound...].unicodeScalars.first?.value == 0x301 { continue }
            let key = word.lowercased().replacingOccurrences(of: "’", with: "'").replacingOccurrences(of: "ʼ", with: "'")
            let custom = UserDefaults.standard.dictionary(forKey: "ovStressOverrides") as? [String: Int] ?? [:]
            let before = String(text[..<source.lowerBound].suffix(45)).lowercased()
            let after = String(text[source.upperBound...].prefix(45)).lowercased()
            let context = before + " " + after
            let contextual: Int? = {
                switch key {
                case "замок":
                    if ["ключ", "двер", "відкрити", "зачинити"].contains(where: { context.contains($0) }) { return 4 }
                    if ["середньовіч", "палац", "фортец", "старовин"].contains(where: { context.contains($0) }) { return 2 }
                case "атлас":
                    if ["карт", "географ", "анатом"].contains(where: { context.contains($0) }) { return 1 }
                    if ["тканин", "шовк"].contains(where: { context.contains($0) }) { return 4 }
                case "мука":
                    if ["борош", "тісто", "пшенич"].contains(where: { context.contains($0) }) { return 4 }
                    if ["страждан", "біль", "терпі"].contains(where: { context.contains($0) }) { return 2 }
                default: break
                }
                return nil
            }()
            sqlite3_reset(stmt); sqlite3_clear_bindings(stmt)
            sqlite3_bind_text(stmt, 1, key, -1, transient)
            let found = sqlite3_step(stmt) == SQLITE_ROW
            guard let pos = custom[key] ?? contextual ?? (found ? Int(sqlite3_column_int(stmt, 0)) : nil) else { continue }
            let letters = Array(word)
            guard pos > 0, pos <= letters.count, "аеєиіїоуюяАЕЄИІЇОУЮЯ".contains(letters[pos-1]) else { continue }
            result.replaceSubrange(target, with: String(letters.prefix(pos)) + "\u{0301}" + String(letters.dropFirst(pos)))
        }
        return result
    }
}
