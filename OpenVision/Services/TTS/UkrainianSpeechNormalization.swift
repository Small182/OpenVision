import Foundation

enum UkrainianSpeechNormalization {
    static func apply(_ text: String) -> String {
        var result = text
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "uk_UA")
        formatter.numberStyle = .spellOut

        func spell(_ n: Int) -> String {
            formatter.string(from: NSNumber(value: n)) ?? String(n)
        }
        func number(_ raw: String) -> (String, Int, Bool)? {
            let negative = raw.hasPrefix("-") || raw.hasPrefix("−") || raw.hasPrefix("–")
            let positive = raw.hasPrefix("+")
            let parts = raw.trimmingCharacters(in: CharacterSet(charactersIn: "-−–+")).replacingOccurrences(of: ",", with: ".").split(separator: ".")
            guard let first = parts.first, let n = Int(first) else { return nil }
            var spoken = (negative ? "мінус " : positive ? "плюс " : "") + spell(n)
            if parts.count == 2 {
                spoken += " кома " + parts[1].compactMap { $0.wholeNumberValue }.map { spell($0) }.joined(separator: " ")
            }
            return (spoken, n, parts.count == 2)
        }
        let units: [(String, String, String, String)] = [
            (#"°\s*[CСcс]"#, "градус Цельсія", "градуси Цельсія", "градусів Цельсія"),
            (#"°\s*[Ff]"#, "градус Фаренгейта", "градуси Фаренгейта", "градусів Фаренгейта"),
            (#"°"#, "градус", "градуси", "градусів"),
            (#"[mм]\s*/\s*[sс]"#, "метр на секунду", "метри на секунду", "метрів на секунду"),
            (#"(?:km|км)\s*/\s*(?:h|год)"#, "кілометр на годину", "кілометри на годину", "кілометрів на годину"),
            (#"(?:hPa|гПа)"#, "гектопаскаль", "гектопаскалі", "гектопаскалів"),
            (#"(?:mm|мм)"#, "міліметр", "міліметри", "міліметрів"),
            (#"кг"#, "кілограм", "кілограми", "кілограмів"),
            (#"км"#, "кілометр", "кілометри", "кілометрів"),
            (#"мл"#, "мілілітр", "мілілітри", "мілілітрів"),
            (#"грн"#, "гривня", "гривні", "гривень"),
            (#"%"#, "відсоток", "відсотки", "відсотків")
        ]
        let numeric = #"([+\-−–]?\d+(?:[.,]\d+)?)"#
        for (unit, one, few, many) in units {
            let pattern = #"(?<![\p{L}\d.,])"# + numeric + #"\s*(?:"# + unit + #")(?!\p{L})"#
            guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { continue }
            for match in regex.matches(in: result, range: NSRange(result.startIndex..., in: result)).reversed() {
                guard let range = Range(match.range, in: result), let digits = Range(match.range(at: 1), in: result), let (spoken, n, fractional) = number(String(result[digits])) else { continue }
                let noun = fractional ? (one == "гривня" ? "гривні" : one.replacingOccurrences(of: "градус ", with: "градуса ").replacingOccurrences(of: "метр на", with: "метра на")) : n % 10 == 1 && n % 100 != 11 ? one : (2...4).contains(n % 10) && !(12...14).contains(n % 100) ? few : many
                let adjusted = one == "гривня" && !fractional && n % 100 != 11 && n % 10 == 1 ? spoken.replacingOccurrences(of: "один", with: "одна") : one == "гривня" && !fractional && n % 100 != 12 && n % 10 == 2 ? spoken.replacingOccurrences(of: "два", with: "дві") : spoken
                result.replaceSubrange(range, with: adjusted + " " + noun)
            }
        }
        guard let regex = try? NSRegularExpression(pattern: #"(?<![\p{L}\d.,])"# + numeric + #"(?![\p{L}\d]|[.,]\d)"#) else { return result }
        for match in regex.matches(in: result, range: NSRange(result.startIndex..., in: result)).reversed() {
            guard let range = Range(match.range, in: result), let (spoken, _, _) = number(String(result[range])) else { continue }
            result.replaceSubrange(range, with: spoken)
        }
        return result
    }
}
