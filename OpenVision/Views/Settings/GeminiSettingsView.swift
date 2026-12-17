// OpenVision - GeminiSettingsView.swift
// Gemini Live API key configuration

import SwiftUI

struct GeminiSettingsView: View {
    // MARK: - Environment

    @EnvironmentObject var settingsManager: SettingsManager
    @Environment(\.dismiss) private var dismiss

    // MARK: - State

    @State private var apiKey: String = ""
    @State private var videoFPS: Int = 1

    // MARK: - Body

    var body: some View {
        Form {
            // API Key
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Ключ API")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    SecureField("Твій ключ API Gemini", text: $apiKey)
                        .autocapitalization(.none)
                        .autocorrectionDisabled()
                }
            } header: {
                Text("Авторизація")
            } footer: {
                if apiKey.isEmpty {
                    HStack(spacing: 4) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(.orange)
                        Text("Потрібен для режиму Gemini Live")
                            .foregroundColor(.orange)
                    }
                    .font(.caption)
                } else {
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                        Text("Ключ API налаштовано")
                            .foregroundColor(.green)
                    }
                    .font(.caption)
                }
            }

            // Video Settings
            Section {
                Picker("Частота кадрів відео", selection: $videoFPS) {
                    Text("1 кадр/с (рекомендовано)").tag(1)
                    Text("2 FPS").tag(2)
                    Text("5 FPS").tag(5)
                }
            } header: {
                Text("Потік відео")
            } footer: {
                Text("Вища частота кадрів потребує більше трафіку та квоти API. Для більшості завдань рекомендовано 1 кадр/с.")
            }

            // Help
            Section {
                Link(destination: URL(string: "https://aistudio.google.com/app/apikey")!) {
                    HStack {
                        Text("Отримати ключ API")
                        Spacer()
                        Image(systemName: "arrow.up.right.square")
                            .foregroundColor(.secondary)
                    }
                }

                Link(destination: URL(string: "https://ai.google.dev/gemini-api/docs/live-api")!) {
                    HStack {
                        Text("Документація Gemini Live")
                        Spacer()
                        Image(systemName: "arrow.up.right.square")
                            .foregroundColor(.secondary)
                    }
                }
            } header: {
                Text("Допомога")
            } footer: {
                Text("Gemini Live забезпечує голосову взаємодію та аналіз зображень у реальному часі з голосовими відповідями.")
            }

            // Info
            Section {
                HStack {
                    Text("Вхідний звук")
                    Spacer()
                    Text("16kHz PCM")
                        .foregroundColor(.secondary)
                }
                HStack {
                    Text("Вихідний звук")
                    Spacer()
                    Text("24kHz PCM")
                        .foregroundColor(.secondary)
                }
                HStack {
                    Text("Формат відео")
                    Spacer()
                    Text("JPEG @ \(videoFPS) FPS")
                        .foregroundColor(.secondary)
                }
            } header: {
                Text("Технічні деталі")
            }
        }
        .navigationTitle("Gemini Live")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            apiKey = settingsManager.settings.geminiAPIKey
            videoFPS = settingsManager.settings.geminiVideoFPS
        }
        .onDisappear {
            saveSettings()
        }
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Зберегти") {
                    saveSettings()
                    dismiss()
                }
            }
        }
    }

    // MARK: - Methods

    private func saveSettings() {
        settingsManager.settings.geminiAPIKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        settingsManager.settings.geminiVideoFPS = videoFPS
        settingsManager.saveNow()
    }
}

#Preview {
    NavigationStack {
        GeminiSettingsView()
            .environmentObject(SettingsManager.shared)
    }
}
