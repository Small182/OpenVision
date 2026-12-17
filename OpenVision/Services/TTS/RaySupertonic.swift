import Foundation
import Supertonic

enum OVSupertonicError: LocalizedError { case failure(String); var errorDescription: String? { switch self { case .failure(let message): return message } } }
actor RaySupertonic {
    nonisolated static let available = true
    static let shared = RaySupertonic()
    private var engine: Supertonic?
    nonisolated static var assets: ModelAssets {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first ?? ModelAssets.defaultDirectory
        return ModelAssets(directory: base.appendingPathComponent("Supertonic/3/\(ModelAssets.revision)", isDirectory: true))
    }
    func download() async throws {
        let directory = Self.assets.directory
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true, attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication])
        var url = directory
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try url.setResourceValues(values)
        _ = try await ModelAssets.download(to: directory)
        if let files = FileManager.default.enumerator(at: directory, includingPropertiesForKeys: nil) {
            for case let file as URL in files { try? FileManager.default.setAttributes([.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication], ofItemAtPath: file.path) }
        }
    }
    func audio(_ text: String) async throws -> Data {
        guard Self.assets.isComplete else { throw OVSupertonicError.failure("Завантажте модель Supertonic у параметрах.") }
        if engine == nil { engine = try Supertonic(assets: Self.assets, threads: 2) }
        guard let engine else { throw OVSupertonicError.failure("Supertonic недоступний.") }
        let voice = Voice(rawValue: UserDefaults.standard.string(forKey: "supertonicVoice") ?? "F1") ?? .female1
        let lang: SynthesisLanguage = .ukrainian
        let spokenText = RayUkrainianStress.apply(UkrainianProsody.prepare(UkrainianSpeechNormalization.apply(text)))
        let audio = try await engine.synthesize(spokenText, in: lang, with: voice, options: SynthesisOptions(quality: .balanced))
        try Task.checkCancellation()
        guard !audio.samples.isEmpty else { throw OVSupertonicError.failure("Supertonic не повернув звук.") }
        return audio.wavData
    }
}

// Preserve sentence punctuation for the model's learned intonation.
private enum UkrainianProsody {
    static func prepare(_ text: String) -> String {
        text.replacingOccurrences(of: "…", with: "...")
            .replacingOccurrences(of: #"[ \t]+([?!,;:])"#, with: "$1", options: .regularExpression)
            .replacingOccurrences(of: #"\n{2,}"#, with: "\n", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
