// OpenVision - OpenClawSettingsView.swift
// OpenClaw gateway URL and auth token configuration

import SwiftUI

struct OpenClawSettingsView: View {
    // MARK: - Environment

    @EnvironmentObject var settingsManager: SettingsManager
    @Environment(\.dismiss) private var dismiss

    // MARK: - State

    @State private var gatewayURL: String = ""
    @State private var authToken: String = ""
    @State private var isTestingConnection: Bool = false
    @State private var connectionTestResult: ConnectionTestResult?

    enum ConnectionTestResult {
        case success
        case failure(String)
    }

    // MARK: - Body

    var body: some View {
        Form {
            // Connection Settings
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text("URL шлюзу")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    TextField("wss://openclaw.example.com", text: $gatewayURL)
                        .textContentType(.URL)
                        .autocapitalization(.none)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("Токен авторизації")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    SecureField("Твій токен авторизації", text: $authToken)
                        .autocapitalization(.none)
                        .autocorrectionDisabled()
                }
            } header: {
                Text("Зʼєднання")
            } footer: {
                Text("Введи WebSocket-адресу шлюзу OpenClaw і токен авторизації.")
            }

            // Test Connection
            Section {
                Button {
                    testConnection()
                } label: {
                    HStack {
                        Spacer()
                        if isTestingConnection {
                            ProgressView()
                                .padding(.trailing, 8)
                            Text("Testing...")
                        } else {
                            Text("Перевірити зʼєднання")
                        }
                        Spacer()
                    }
                }
                .disabled(gatewayURL.isEmpty || authToken.isEmpty || isTestingConnection)

                if let result = connectionTestResult {
                    HStack {
                        switch result {
                        case .success:
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                            Text("Зʼєднання успішне!")
                                .foregroundColor(.green)
                        case .failure(let message):
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.red)
                            Text(message)
                                .foregroundColor(.red)
                                .font(.caption)
                        }
                    }
                }
            }

            // Help
            Section {
                Link(destination: URL(string: "https://github.com/openclaw/openclaw")!) {
                    HStack {
                        Text("Отримати OpenClaw")
                        Spacer()
                        Image(systemName: "arrow.up.right.square")
                            .foregroundColor(.secondary)
                    }
                }

                Link(destination: URL(string: "https://openclaw.ai/docs/setup")!) {
                    HStack {
                        Text("Посібник із налаштування")
                        Spacer()
                        Image(systemName: "arrow.up.right.square")
                            .foregroundColor(.secondary)
                    }
                }
            } header: {
                Text("Допомога")
            } footer: {
                Text("OpenClaw працює на локальному компʼютері або хмарному сервері та має понад 56 інструментів автоматизації.")
            }
        }
        .navigationTitle("OpenClaw")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            gatewayURL = settingsManager.settings.openClawGatewayURL
            authToken = settingsManager.settings.openClawAuthToken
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
        settingsManager.settings.openClawGatewayURL = gatewayURL.trimmingCharacters(in: .whitespacesAndNewlines)
        settingsManager.settings.openClawAuthToken = authToken.trimmingCharacters(in: .whitespacesAndNewlines)
        settingsManager.saveNow()
    }

    private func testConnection() {
        // Save settings first so the service has the latest values
        saveSettings()

        isTestingConnection = true
        connectionTestResult = nil

        Task {
            let result = await OpenClawService.shared.testConnection()

            await MainActor.run {
                isTestingConnection = false

                switch result {
                case .success:
                    connectionTestResult = .success
                case .failure(let error):
                    connectionTestResult = .failure(error.localizedDescription)
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        OpenClawSettingsView()
            .environmentObject(SettingsManager.shared)
    }
}
