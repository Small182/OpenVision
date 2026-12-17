// OpenVision - GlassesSettingsView.swift
// Meta Ray-Ban glasses registration and status

import SwiftUI
import MWDATCore

struct GlassesSettingsView: View {
    // MARK: - Environment

    @EnvironmentObject var glassesManager: GlassesManager

    // MARK: - State

    @State private var isRegistering: Bool = false
    @State private var errorMessage: String?
    @State private var showingUnregisterConfirmation: Bool = false

    // MARK: - Body

    var body: some View {
        Form {
            // Registration Section
            Section {
                if glassesManager.isRegistered {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                        Text("Зареєстровано")
                            .foregroundColor(.green)
                        Spacer()
                        Button("Скасувати реєстрацію") {
                            showingUnregisterConfirmation = true
                        }
                        .foregroundColor(.red)
                        .font(.caption)
                    }
                } else {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Зареєструйся через Meta AI для доступу до окулярів")
                            .font(.subheadline)
                            .foregroundColor(.secondary)

                        Button {
                            register()
                        } label: {
                            HStack {
                                Spacer()
                                if isRegistering {
                                    ProgressView()
                                        .padding(.trailing, 8)
                                    Text("Відкриваю Meta AI…")
                                } else {
                                    Image(systemName: "person.badge.plus")
                                    Text("Зареєструвати застосунок")
                                }
                                Spacer()
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(isRegistering)
                    }
                }

                if let error = errorMessage {
                    HStack {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(.orange)
                        Text(error)
                            .font(.caption)
                            .foregroundColor(.orange)
                    }
                }
            } header: {
                Text("Реєстрація")
            } footer: {
                Text("Під час реєстрації відкриється Meta AI, де потрібно дозволити OpenVision доступ до окулярів.")
            }

            // Device Status Section
            if glassesManager.isRegistered {
                Section {
                    HStack {
                        Text("Підключені пристрої")
                        Spacer()
                        Text("\(glassesManager.connectedDeviceCount)")
                            .foregroundColor(.secondary)
                    }

                    if let device = glassesManager.connectedDevice {
                        HStack {
                            Text("Активний пристрій")
                            Spacer()
                            Text(device)
                                .foregroundColor(.secondary)
                        }
                    }

                    HStack {
                        Text("Передавання відео")
                        Spacer()
                        if glassesManager.isStreaming {
                            HStack(spacing: 4) {
                                Circle()
                                    .fill(.red)
                                    .frame(width: 8, height: 8)
                                Text("Активний")
                                    .foregroundColor(.red)
                            }
                        } else {
                            Text("Неактивний")
                                .foregroundColor(.secondary)
                        }
                    }
                } header: {
                    Text("Стан пристрою")
                }

                // Camera Controls
                Section {
                    Button {
                        Task {
                            await glassesManager.startStreaming()
                        }
                    } label: {
                        Label("Запустити камеру", systemImage: "video")
                    }
                    .disabled(glassesManager.isStreaming)

                    // Stages/updates the on-glasses developer component (DWA) via Meta AI.
                    // Sessions die with "Device unavailable"/"Session ended by device" when the
                    // DWA is missing ("DWA did not report its version" in the SDK log) — this is
                    // the SDK's recovery path for that state.
                    Button {
                        Task {
                            do {
                                try await Wearables.shared.openDATGlassesAppUpdate()
                            } catch {
                                glassesManager.errorMessage = "Не вдалося передати запит оновлення окулярів: \(error.localizedDescription)"
                            }
                        }
                    } label: {
                        Label("Встановити / оновити застосунок окулярів", systemImage: "arrow.down.circle")
                    }

                    Button {
                        Task {
                            await glassesManager.stopStreaming()
                        }
                    } label: {
                        Label("Зупинити камеру", systemImage: "video.slash")
                    }
                    .disabled(!glassesManager.isStreaming)

                    Button {
                        Task {
                            await glassesManager.capturePhoto()
                        }
                    } label: {
                        Label("Зробити фото", systemImage: "camera")
                    }
                    .disabled(!glassesManager.isStreaming)
                } header: {
                    Text("Керування камерою")
                } footer: {
                    Text("Використовуй керування камерою для перевірки зʼєднання з окулярами.")
                }
            }

            // Help Section
            Section {
                Link(destination: URL(string: "https://developer.meta.com/docs/wearables")!) {
                    HStack {
                        Text("Документація Meta Wearables")
                        Spacer()
                        Image(systemName: "arrow.up.right.square")
                            .foregroundColor(.secondary)
                    }
                }

                NavigationLink {
                    TroubleshootingView()
                } label: {
                    Text("Усунення несправностей")
                }
            } header: {
                Text("Допомога")
            }
        }
        .navigationTitle("Окуляри")
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog(
            "Відʼєднати окуляри",
            isPresented: $showingUnregisterConfirmation,
            titleVisibility: .visible
        ) {
            Button("Скасувати реєстрацію", role: .destructive) {
                Task {
                    await glassesManager.unregister()
                }
            }
            Button("Скасувати", role: .cancel) {}
        } message: {
            Text("Окуляри буде відʼєднано від OpenVision. Для повторного використання знадобиться реєстрація.")
        }
        .alert("Помилка", isPresented: .constant(glassesManager.errorMessage != nil)) {
            Button("ОК") {
                glassesManager.errorMessage = nil
            }
        } message: {
            if let error = glassesManager.errorMessage {
                Text(error)
            }
        }
    }

    // MARK: - Methods

    private func register() {
        isRegistering = true
        errorMessage = nil

        Task {
            do {
                try await glassesManager.register()
                await MainActor.run {
                    isRegistering = false
                }
            } catch {
                await MainActor.run {
                    isRegistering = false
                    errorMessage = error.localizedDescription
                }
            }
        }
    }
}

// MARK: - Troubleshooting View

struct TroubleshootingView: View {
    var body: some View {
        List {
            Section("Проблеми реєстрації") {
                TroubleshootingItem(
                    title: "Meta AI не відкривається",
                    solution: "Переконайся, що Meta AI встановлено й ти увійшов до акаунта."
                )
                TroubleshootingItem(
                    title: "Помилка реєстрації",
                    solution: "Увімкни режим розробника в Meta AI та спробуй ще раз."
                )
                TroubleshootingItem(
                    title: "Застосунок не відображається в Meta AI",
                    solution: "Перевір правильність налаштування Meta App ID."
                )
            }

            Section("Проблеми зʼєднання") {
                TroubleshootingItem(
                    title: "Пристроїв не знайдено",
                    solution: "Переконайся, що окуляри спарені з iPhone через Bluetooth."
                )
                TroubleshootingItem(
                    title: "Потік відео не запускається",
                    solution: "Закрий інші застосунки, що можуть використовувати камеру окулярів."
                )
                TroubleshootingItem(
                    title: "Низька якість відео",
                    solution: "Переконайся, що освітлення достатнє, а Bluetooth-зʼєднання стабільне."
                )
            }
        }
        .navigationTitle("Усунення несправностей")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct TroubleshootingItem: View {
    let title: String
    let solution: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.subheadline)
                .fontWeight(.medium)
            Text(solution)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    NavigationStack {
        GlassesSettingsView()
            .environmentObject(GlassesManager.shared)
    }
}
