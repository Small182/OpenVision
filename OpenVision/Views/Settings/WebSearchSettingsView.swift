// OpenVision - WebSearchSettingsView.swift
// Configure the web-search provider. Tavily (free tier) returns real live content for the
// assistant to summarize; Keenable is an optional source (off by default) that works without
// a key; DuckDuckGo is the keyless fallback.

import SwiftUI

struct WebSearchSettingsView: View {
    @EnvironmentObject var settingsManager: SettingsManager
    @State private var apiKey: String = ""
    @State private var keenableEnabled = false
    @State private var keenableKey: String = ""

    var body: some View {
        Form {
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Ключ API Tavily")
                        .font(.caption).foregroundColor(.secondary)
                    SecureField("tvly-…", text: $apiKey)
                        .autocapitalization(.none)
                        .autocorrectionDisabled()
                }
            } header: {
                Text("Tavily (рекомендовано)")
            } footer: {
                if apiKey.trimmingCharacters(in: .whitespaces).isEmpty {
                    Label(keenableEnabled
                          ? "Без ключа — пошук використовує Keenable, потім DuckDuckGo, якщо Keenable не має відповіді."
                          : "Без ключа пошук використовує DuckDuckGo, який менш надійний для поточних новин, цін і результатів.",
                          systemImage: "info.circle")
                        .font(.caption).foregroundColor(.secondary)
                } else {
                    Label("Tavily налаштовано — доступ до актуальних даних увімкнено.", systemImage: "checkmark.circle.fill")
                        .font(.caption).foregroundColor(.green)
                }
            }

            Section {
                Toggle("Пошук через Keenable", isOn: $keenableEnabled)
                if keenableEnabled {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Ключ API Keenable (необовʼязково)")
                            .font(.caption).foregroundColor(.secondary)
                        SecureField("Залиш порожнім для використання без ключа", text: $keenableKey)
                            .autocapitalization(.none)
                            .autocorrectionDisabled()
                    }
                }
            } header: {
                Text("Keenable (необовʼязково)")
            } footer: {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Якщо увімкнено, пошукові запити надсилаються до Keenable (keenable.ai), який їх записує. Працює після Tavily та перед DuckDuckGo.")
                    Link("Політика даних Keenable", destination: URL(string: "https://docs.keenable.ai/data-privacy")!)
                }
                .font(.caption)
            }

            Section {
                Link(destination: URL(string: "https://app.tavily.com")!) {
                    HStack {
                        Text("Отримати безкоштовний ключ Tavily")
                        Spacer()
                        Image(systemName: "arrow.up.right.square").foregroundColor(.secondary)
                    }
                }
            } header: {
                Text("Допомога")
            } footer: {
                Text("Tavily — пошуковий API для ШІ-помічників, що повертає актуальний вміст (новини, ціни, результати), а не лише посилання. Безкоштовний тариф підходить для щоденних запитів. Після налаштування він є основним джерелом пошуку; DuckDuckGo залишається резервним без ключа.")
            }
        }
        .navigationTitle("Пошук в інтернеті")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            apiKey = settingsManager.settings.tavilyAPIKey
            keenableEnabled = settingsManager.settings.keenableSearchEnabled
            keenableKey = settingsManager.settings.keenableAPIKey
        }
        .onDisappear { save() }
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Зберегти") { save() }
            }
        }
    }

    private func save() {
        settingsManager.settings.tavilyAPIKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        settingsManager.settings.keenableSearchEnabled = keenableEnabled
        settingsManager.settings.keenableAPIKey = keenableKey.trimmingCharacters(in: .whitespacesAndNewlines)
        settingsManager.saveNow()
    }
}

#Preview {
    NavigationStack {
        WebSearchSettingsView().environmentObject(SettingsManager.shared)
    }
}
