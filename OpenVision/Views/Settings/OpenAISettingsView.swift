// OpenVision - OpenAISettingsView.swift
// OpenAI (and OpenAI-compatible) backend configuration: API key, or ChatGPT subscription sign-in.

import SwiftUI

struct OpenAISettingsView: View {
    @EnvironmentObject var settingsManager: SettingsManager
    @Environment(\.dismiss) private var dismiss

    @State private var authMode: OpenAIAuthMode = .apiKey
    @State private var apiKey: String = ""
    @State private var model: String = "gpt-4o-mini"
    @State private var baseURL: String = "https://api.openai.com/v1"

    // ChatGPT subscription
    @State private var subscriptionModel: String = ChatGPTSubscription.defaultModel
    @State private var isSignedIn = OAuthTokenStore.shared.isSignedIn(ChatGPTSubscription.provider)
    @State private var isSigningIn = false
    @State private var subscriptionModels: [ChatGPTSubscription.Model] = []
    @State private var subscriptionError: String?

    var body: some View {
        Form {
            Section {
                Picker("Спосіб підключення", selection: $authMode) {
                    ForEach(OpenAIAuthMode.allCases) { mode in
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
            case .chatGPTSubscription: subscriptionSections
            }
        }
        .navigationTitle("OpenAI")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            authMode = settingsManager.settings.openAIAuthMode
            apiKey = settingsManager.settings.openAIAPIKey
            model = settingsManager.settings.openAIModel
            baseURL = settingsManager.settings.openAIBaseURL
            subscriptionModel = settingsManager.settings.openAISubscriptionModel
            isSignedIn = OAuthTokenStore.shared.isSignedIn(ChatGPTSubscription.provider)
        }
        .task(id: isSignedIn) { await loadSubscriptionModels() }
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
        // API Key
        Section {
            VStack(alignment: .leading, spacing: 4) {
                Text("Ключ API")
                    .font(.caption)
                    .foregroundColor(.secondary)
                SecureField("sk-…", text: $apiKey)
                    .autocapitalization(.none)
                    .autocorrectionDisabled()
            }
        } header: {
            Text("Авторизація")
        } footer: {
            if apiKey.isEmpty {
                Label("Потрібен для режиму OpenAI", systemImage: "exclamationmark.triangle.fill")
                    .foregroundColor(.orange).font(.caption)
            } else {
                Label("Ключ API налаштовано", systemImage: "checkmark.circle.fill")
                    .foregroundColor(.green).font(.caption)
            }
        }

        // Model
        Section {
            TextField("Модель", text: $model)
                .autocapitalization(.none)
                .autocorrectionDisabled()
        } header: {
            Text("Модель")
        } footer: {
            Text("Наприклад, gpt-4o-mini (недорога модель з аналізом фото), gpt-4o або будь-яка модель твого API.")
        }

        // Endpoint (for OpenAI-compatible servers)
        Section {
            TextField("Базова URL-адреса", text: $baseURL)
                .autocapitalization(.none)
                .autocorrectionDisabled()
                .keyboardType(.URL)
        } header: {
            Text("Кінцева точка API")
        } footer: {
            Text("За замовчуванням OpenAI. Можна вказати будь-який OpenAI-сумісний API (OpenRouter, локальний сервер тощо). Без кінцевого слеша.")
        }

        // Help
        Section {
            Link(destination: URL(string: "https://platform.openai.com/api-keys")!) {
                HStack {
                    Text("Отримати ключ API")
                    Spacer()
                    Image(systemName: "arrow.up.right.square").foregroundColor(.secondary)
                }
            }
        } header: {
            Text("Допомога")
        } footer: {
            Text("OpenAI — хмарна модель для тексту й аналізу фото. Підходить для перевірки голосових і візуальних запитів.")
        }
    }

    // MARK: - ChatGPT subscription

    @ViewBuilder
    private var subscriptionSections: some View {
        Section {
            if isSignedIn {
                Label("Вхід до ChatGPT виконано", systemImage: "checkmark.circle.fill")
                    .foregroundColor(.green)
                Button("Вийти", role: .destructive) {
                    OAuthTokenStore.shared.signOut(ChatGPTSubscription.provider)
                    isSignedIn = false
                    subscriptionModels = []
                }
            } else {
                Button {
                    Task { await signIn() }
                } label: {
                    HStack {
                        Text("Увійти через ChatGPT")
                        Spacer()
                        if isSigningIn { ProgressView() }
                    }
                }
                .disabled(isSigningIn)
            }
        } header: {
            Text("Акаунт")
        } footer: {
            if let subscriptionError {
                Label(subscriptionError, systemImage: "exclamationmark.triangle.fill")
                    .foregroundColor(.orange).font(.caption)
            } else {
                Text("Вхід як у Codex CLI. Це не офіційний API OpenAI, тому він може змінитися або припинити працювати.")
            }
        }

        Section {
            if subscriptionModels.isEmpty {
                TextField("Модель", text: $subscriptionModel)
                    .autocapitalization(.none)
                    .autocorrectionDisabled()
            } else {
                Picker("Модель", selection: $subscriptionModel) {
                    ForEach(modelChoices) { model in
                        Text(model.displayName).tag(model.slug)
                    }
                }
            }
        } header: {
            Text("Модель")
        } footer: {
            Text("Моделі, доступні у твоєму тарифі. Менші моделі відповідають швидше, що важливо для голосу.")
        }
    }

    /// The live list, plus the saved model if the server no longer lists it (so the Picker
    /// always has a matching tag).
    private var modelChoices: [ChatGPTSubscription.Model] {
        if subscriptionModels.contains(where: { $0.slug == subscriptionModel }) { return subscriptionModels }
        return [ChatGPTSubscription.Model(slug: subscriptionModel, displayName: subscriptionModel)] + subscriptionModels
    }

    private func signIn() async {
        isSigningIn = true
        subscriptionError = nil
        defer { isSigningIn = false }
        do {
            try await OAuthSignIn.signIn(ChatGPTSubscription.provider)
            isSignedIn = true
        } catch OAuthError.cancelled {
            // User closed the sheet — nothing to report.
        } catch {
            subscriptionError = error.localizedDescription
        }
    }

    private func loadSubscriptionModels() async {
        guard isSignedIn else { return }
        do {
            subscriptionModels = try await ChatGPTSubscription.fetchModels()
            subscriptionError = nil
        } catch is CancellationError {
            // SwiftUI restarted the task (e.g. the sign-in state changed) — not a failure.
        } catch let error as URLError where error.code == .cancelled {
            // Same, surfaced by URLSession.
        } catch {
            subscriptionError = error.localizedDescription
            isSignedIn = OAuthTokenStore.shared.isSignedIn(ChatGPTSubscription.provider)
        }
    }

    private func saveSettings() {
        settingsManager.settings.openAIAuthMode = authMode
        settingsManager.settings.openAIAPIKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedModel = model.trimmingCharacters(in: .whitespacesAndNewlines)
        settingsManager.settings.openAIModel = trimmedModel.isEmpty ? "gpt-4o-mini" : trimmedModel
        var url = baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        if url.hasSuffix("/") { url.removeLast() }
        settingsManager.settings.openAIBaseURL = url.isEmpty ? "https://api.openai.com/v1" : url
        let trimmedSubscriptionModel = subscriptionModel.trimmingCharacters(in: .whitespacesAndNewlines)
        settingsManager.settings.openAISubscriptionModel = trimmedSubscriptionModel.isEmpty
            ? ChatGPTSubscription.defaultModel : trimmedSubscriptionModel
        settingsManager.saveNow()
    }
}

#Preview {
    NavigationStack {
        OpenAISettingsView().environmentObject(SettingsManager.shared)
    }
}
