// OpenVision - AIBackendSettingsView.swift
// AI backend selection and configuration

import SwiftUI

struct AIBackendSettingsView: View {
    // MARK: - Environment

    @EnvironmentObject var settingsManager: SettingsManager

    // MARK: - Body

    var body: some View {
        Form {
            // Backend Selection
            Section {
                ForEach(AIBackendType.allCases, id: \.self) { backend in
                    Button {
                        settingsManager.settings.aiBackend = backend
                    } label: {
                        HStack {
                            Image(systemName: backend.icon)
                                .foregroundColor(Theme.accent)
                                .frame(width: 24)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(backend.displayName)
                                    .foregroundColor(.primary)
                                Text(backend.description)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }

                            Spacer()

                            if settingsManager.settings.aiBackend == backend {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(Theme.accent)
                            }
                        }
                    }
                }
            } header: {
                Text("Вибір моделі ШІ")
            } footer: {
                Text("OpenClaw пропонує більше інструментів і приватність. Gemini Live працює з меншою затримкою.")
            }

            // Backend Configuration Links
            Section {
                NavigationLink {
                    OpenClawSettingsView()
                } label: {
                    HStack {
                        Label("Налаштування OpenClaw", systemImage: "terminal")
                        Spacer()
                        configurationBadge(configured: settingsManager.settings.isOpenClawConfigured)
                    }
                }

                NavigationLink {
                    GeminiSettingsView()
                } label: {
                    HStack {
                        Label("Налаштування Gemini", systemImage: "waveform")
                        Spacer()
                        configurationBadge(configured: settingsManager.settings.isGeminiConfigured)
                    }
                }

                NavigationLink {
                    OpenAISettingsView()
                } label: {
                    HStack {
                        Label("Налаштування OpenAI", systemImage: "sparkles")
                        Spacer()
                        configurationBadge(configured: settingsManager.settings.isOpenAIConfigured)
                    }
                }

                NavigationLink {
                    GrokSettingsView()
                } label: {
                    HStack {
                        Label("Налаштування Grok", systemImage: "bolt")
                        Spacer()
                        configurationBadge(configured: settingsManager.settings.isGrokConfigured)
                    }
                }

                NavigationLink {
                    HermesSettingsView()
                } label: {
                    HStack {
                        Label("Налаштування Hermes", systemImage: "server.rack")
                        Spacer()
                        configurationBadge(configured: settingsManager.settings.isHermesConfigured)
                    }
                }

                NavigationLink {
                    AppleIntelligenceSettingsView()
                } label: {
                    HStack {
                        Label("Apple Intelligence", systemImage: "apple.logo")
                        Spacer()
                        configurationBadge(configured: AppleFoundationService.shared.isAvailable)
                    }
                }

                NavigationLink {
                    GemmaSettingsView()
                } label: {
                    HStack {
                        Label("Локальні моделі", systemImage: "cpu")
                        Spacer()
                        configurationBadge(configured: settingsManager.settings.isLocalGemmaConfigured)
                    }
                }
            } header: {
                Text("Конфігурація")
            }
        }
        .navigationTitle("Модель ШІ")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Helper Views

    @ViewBuilder
    private func configurationBadge(configured: Bool) -> some View {
        if configured {
            HStack(spacing: 4) {
                Text("Налаштовано")
                    .font(.caption)
                    .foregroundColor(.green)
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.green)
                    .font(.caption)
            }
        } else {
            HStack(spacing: 4) {
                Text("Не налаштовано")
                    .font(.caption)
                    .foregroundColor(.orange)
                Image(systemName: "exclamationmark.circle.fill")
                    .foregroundColor(.orange)
                    .font(.caption)
            }
        }
    }
}

#Preview {
    NavigationStack {
        AIBackendSettingsView()
            .environmentObject(SettingsManager.shared)
    }
}
