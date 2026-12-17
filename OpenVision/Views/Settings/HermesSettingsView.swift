// OpenVision - HermesSettingsView.swift
// Hermes Agent backend configuration: the API server address and key, or a sign-in to the Hermes
// web UI with its username and password.

import SwiftUI

struct HermesSettingsView: View {
    @EnvironmentObject var settingsManager: SettingsManager
    @Environment(\.dismiss) private var dismiss

    @State private var authMode = SettingsManager.shared.settings.hermesAuthMode
    @State private var serverURL = SettingsManager.shared.settings.hermesServerURL
    @State private var apiKey = SettingsManager.shared.settings.hermesAPIKey
    @State private var dashboardURL = SettingsManager.shared.settings.hermesDashboardURL
    @State private var isSignedIn = HermesSettingsView.signedIn(to: SettingsManager.shared.settings.hermesDashboardURL)
    @State private var isSigningIn = false
    @State private var signInError: String?

    private enum TestState: Equatable {
        case idle, testing
        case ok(String)
        case failed(String)
    }
    @State private var testState: TestState = .idle

    var body: some View {
        Form {
            Section {
                Picker("Спосіб підключення", selection: $authMode) {
                    ForEach(HermesAuthMode.allCases) { mode in
                        ConnectMethodRow(title: mode.displayName, summary: mode.summary, icon: mode.icon).tag(mode)
                    }
                }
                .pickerStyle(.inline)
                .labelsHidden()
            } header: {
                Text("Спосіб підключення")
            }

            switch authMode {
            case .apiKey: apiKeySections
            case .password: passwordSections
            }

            Section {
                Link(destination: URL(string: "https://github.com/NousResearch/hermes-agent/blob/main/website/docs/user-guide/features/api-server.md")!) {
                    HStack {
                        Text("Посібник з API-сервера Hermes")
                        Spacer()
                        Image(systemName: "arrow.up.right.square").foregroundColor(.secondary)
                    }
                }
                Link(destination: URL(string: "https://github.com/NousResearch/hermes-agent/blob/main/website/docs/user-guide/features/web-dashboard.md")!) {
                    HStack {
                        Text("Посібник з вебінтерфейсу Hermes")
                        Spacer()
                        Image(systemName: "arrow.up.right.square").foregroundColor(.secondary)
                    }
                }
            } header: {
                Text("Допомога")
            } footer: {
                Text("Hermes використовує власні інструменти, памʼять і навички; відповіді озвучуються стисло.")
            }
        }
        .navigationTitle("Hermes")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { saveSettings() }
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Зберегти") { saveSettings(); dismiss() }
            }
        }
    }

    // MARK: - API key

    @ViewBuilder
    private var apiKeySections: some View {
        Section {
            TextField("hermes.example.com", text: $serverURL)
                .autocapitalization(.none)
                .autocorrectionDisabled()
                .keyboardType(.URL)
                .onChange(of: serverURL) { _, _ in testState = .idle }
        } header: {
            Text("Сервер")
        } footer: {
            if HermesService.isUnencryptedRemote(serverURL) {
                Label("Адреса не зашифрована. Ключ API передаватиметься відкритим текстом і надає доступ до інструментів Hermes, зокрема термінала. Використовуй HTTPS або адресу Tailscale.",
                      systemImage: "exclamationmark.triangle.fill")
                    .foregroundColor(.orange).font(.caption)
            } else {
                Text("API-сервер Hermes. Додай /p/<profile> для іменованого профілю.")
            }
        }

        Section {
            SecureField("API_SERVER_KEY", text: $apiKey)
                .autocapitalization(.none)
                .autocorrectionDisabled()
                .onChange(of: apiKey) { _, _ in testState = .idle }
        } header: {
            Text("Ключ API")
        } footer: {
            Text("API_SERVER_KEY із файлу ~/.hermes/.env на сервері.")
        }

        Section {
            Button {
                Task { await testConnection() }
            } label: {
                HStack {
                    Text("Перевірити зʼєднання")
                    Spacer()
                    if testState == .testing { ProgressView() }
                }
            }
            .disabled(testState == .testing || serverURL.isEmpty || apiKey.isEmpty)
        } footer: {
            switch testState {
            case .ok(let model):
                Label("Підключено до \(model)", systemImage: "checkmark.circle.fill")
                    .foregroundColor(.green).font(.caption)
            case .failed(let message):
                Label(message, systemImage: "exclamationmark.triangle.fill")
                    .foregroundColor(.orange).font(.caption)
            case .idle, .testing:
                EmptyView()
            }
        }

    }

    // MARK: - Username & password

    @ViewBuilder
    private var passwordSections: some View {
        Section {
            TextField("hermes.example.com", text: $dashboardURL)
                .autocapitalization(.none)
                .autocorrectionDisabled()
                .keyboardType(.URL)
                .disabled(isSignedIn)
        } header: {
            Text("Адреса вебінтерфейсу")
        } footer: {
            if HermesService.isUnencryptedRemote(dashboardURL) {
                Label("Адреса не зашифрована, тому вхід вимкнено. Використовуй HTTPS або Tailscale: вхід до вебінтерфейсу Hermes призначений для довіреної мережі або VPN.",
                      systemImage: "exclamationmark.triangle.fill")
                    .foregroundColor(.orange).font(.caption)
            } else {
                Text("Адреса вебінтерфейсу Hermes. Вийди з акаунта, щоб змінити її.")
            }
        }

        Section {
            if isSignedIn {
                Label("Вхід до Hermes виконано", systemImage: "checkmark.circle.fill")
                    .foregroundColor(.green)
                Button("Вийти", role: .destructive) { signOut() }
            } else {
                Button {
                    Task { await signIn() }
                } label: {
                    HStack {
                        Text("Увійти до Hermes")
                        Spacer()
                        if isSigningIn { ProgressView() }
                    }
                }
                .disabled(isSigningIn || HermesDashboard.base(from: dashboardURL) == nil)
            }
        } header: {
            Text("Акаунт")
        } footer: {
            if let signInError {
                Label(signInError, systemImage: "exclamationmark.triangle.fill")
                    .foregroundColor(.orange).font(.caption)
            } else {
                Text("Вхід відбувається на сторінці Hermes за допомогою імені та пароля. OpenVision зберігає лише токени Hermes у Keychain. Запити на підтвердження озвучуються, відповідай «так» або «ні». Запити на паролі чи секрети завжди відхиляються.")
            }
        }
    }

    private static func signedIn(to dashboardURL: String) -> Bool {
        guard let base = HermesDashboard.base(from: dashboardURL) else { return false }
        return OAuthTokenStore.shared.isSignedIn(HermesDashboard.provider(base: base))
    }

    private func signIn() async {
        guard let base = HermesDashboard.base(from: dashboardURL) else { return }
        saveSettings()
        isSigningIn = true
        signInError = nil
        defer { isSigningIn = false }
        do {
            try await HermesService.checkAppSignIn(base: base)
            try await OAuthSignIn.signIn(HermesDashboard.provider(base: base))
            isSignedIn = true
        } catch OAuthError.cancelled {
            // User closed the sheet.
        } catch {
            signInError = error.localizedDescription
        }
    }

    private func signOut() {
        if let base = HermesDashboard.base(from: dashboardURL) {
            OAuthTokenStore.shared.signOut(HermesDashboard.provider(base: base))
        }
        HermesGatewayClient.shared.disconnect()
        settingsManager.settings.hermesSessions = [:]
        isSignedIn = false
    }

    private func testConnection() async {
        saveSettings()
        testState = .testing
        do {
            let info = try await HermesService.testConnection(serverURL: serverURL, apiKey: apiKey)
            testState = .ok(info.model)
        } catch {
            testState = .failed(error.localizedDescription)
        }
    }

    private func saveSettings() {
        settingsManager.settings.hermesAuthMode = authMode
        settingsManager.settings.hermesDashboardURL = dashboardURL.trimmingCharacters(in: .whitespacesAndNewlines)
        settingsManager.settings.hermesServerURL = serverURL.trimmingCharacters(in: .whitespacesAndNewlines)
        settingsManager.settings.hermesAPIKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        settingsManager.saveNow()
    }
}

#Preview {
    NavigationStack {
        HermesSettingsView().environmentObject(SettingsManager.shared)
    }
}
