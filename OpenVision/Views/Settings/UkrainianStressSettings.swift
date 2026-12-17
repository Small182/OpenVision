import SwiftUI
struct UkrainianStressSettings: View {
    @State private var word = ""
    @State private var position = 1
    @State private var overrides = UserDefaults.standard.dictionary(forKey: "ovStressOverrides") as? [String: Int] ?? [:]
    private var letters: [Character] { Array(word.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)) }
    private var vowels: [Int] { letters.indices.filter { "аеєиіїоуюя".contains(letters[$0]) }.map { $0 + 1 } }
    private func marked(_ key: String, _ pos: Int) -> String {
        let chars = Array(key)
        guard pos > 0, pos <= chars.count else { return key }
        return String(chars.prefix(pos)) + "\u{0301}" + String(chars.dropFirst(pos))
    }
    var body: some View {
        Form {
            Section("Стан словника") {
                Text(RayUkrainianStress.isDictionaryReady ? "Основний словник доступний" : "Основний словник відсутній")
            }
            Section("Власне виправлення") {
                TextField("Слово", text: $word).textInputAutocapitalization(.never)
                ForEach(vowels, id: \.self) { pos in
                    Button { position = pos } label: {
                        HStack { Text(marked(String(letters), pos)); Spacer(); if position == pos { Image(systemName: "checkmark") } }
                    }
                }
                Button("Зберегти") {
                    overrides[String(letters)] = position
                    UserDefaults.standard.set(overrides, forKey: "ovStressOverrides")
                    word = ""
                }.disabled(!vowels.contains(position))
            }
            Section("Збережені виправлення") {
                ForEach(overrides.keys.sorted(), id: \.self) { key in
                    Text(marked(key, overrides[key] ?? 0))
                }.onDelete { offsets in
                    let keys = overrides.keys.sorted()
                    for index in offsets { overrides.removeValue(forKey: keys[index]) }
                    UserDefaults.standard.set(overrides, forKey: "ovStressOverrides")
                }
            }
        }.navigationTitle("Наголоси")
    }
}
