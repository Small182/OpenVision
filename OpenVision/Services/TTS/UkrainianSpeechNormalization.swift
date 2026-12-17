import Foundation
enum UkrainianSpeechNormalization {
    static func apply(_ text: String) -> String {
        var result = text
        let units = ["кг":"кілограмів", "км":"кілометрів", "мл":"мілілітрів", "грн":"гривень", "%":"відсотків"]
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "uk_UA")
        formatter.numberStyle = .spellOut
        for (unit, spoken) in units {
            let pattern = #"(?<![\p{L}\d])([0-9]+)\s*"# + NSRegularExpression.escapedPattern(for: unit) + #"(?!\p{L})"#
            guard let regex = try? NSRegularExpression(pattern: pattern) else { continue }
            for match in regex.matches(in: result, range: NSRange(result.startIndex..., in: result)).reversed() {
                guard let range = Range(match.range, in: result), let digits = Range(match.range(at: 1), in: result), let n = Int(result[digits]) else { continue }
                let singular = n % 10 == 1 && n % 100 != 11
                let few = (2...4).contains(n % 10) && !(12...14).contains(n % 100)
                let forms: [String: [String]] = ["кг":["кілограм","кілограми"],"км":["кілометр","кілометри"],"мл":["мілілітр","мілілітри"],"грн":["гривня","гривні"],"%":["відсоток","відсотки"]]
                let noun = singular ? (forms[unit]?[0] ?? spoken) : few ? (forms[unit]?[1] ?? spoken) : spoken
                if let number = formatter.string(from: NSNumber(value: n)) { result.replaceSubrange(range, with: number + " " + noun) }
            }
        }
        guard let regex = try? NSRegularExpression(pattern: #"(?<![\p{L}\d.,])\d+(?![\p{L}\d.,])"#) else { return result }
        for match in regex.matches(in: result, range: NSRange(result.startIndex..., in: result)).reversed() {
            guard let range = Range(match.range, in: result), let n = Int(result[range]), let spoken = formatter.string(from: NSNumber(value: n)) else { continue }
            result.replaceSubrange(range, with: spoken)
        }
        return result
    }
}
