// OpenVision - VoiceSettingsView.swift
// Voice control settings: wake word, conversation timeout

import SwiftUI
import AVFoundation

struct VoiceSettingsView: View {
    @AppStorage("ovSupertonicEnabled") private var supertonicEnabled = true
    @State private var supertonicStatus = ""
    @State private var supertonicDownloading = false
    // MARK: - Environment

    @EnvironmentObject var settingsManager: SettingsManager


    // MARK: - Computed Properties

    private var selectedVoiceName: String {
        guard let identifier = settingsManager.settings.selectedVoiceIdentifier,
              let voice = AVSpeechSynthesisVoice(identifier: identifier) else {
            return "Системний голос"
        }
        return voice.name
    }

    // MARK: - Body

    /// A "Голос" row that opens a voice list, styled like the Apple Voice row.
    private func voiceRow<Destination: View>(_ title: String, value: String,
                                             @ViewBuilder destination: @escaping () -> Destination) -> some View {
        NavigationLink(destination: destination) {
            HStack {
                Text(title)
                Spacer()
                Text(value).foregroundColor(.secondary)
            }
        }
    }

    /// Shortcut to the credential a cloud voice uses, with its status.
    private func accountRow<Destination: View>(_ title: String, icon: String, connected: Bool,
                                               @ViewBuilder destination: @escaping () -> Destination) -> some View {
        NavigationLink(destination: destination) {
            HStack {
                Label(title, systemImage: icon)
                Spacer()
                Text(connected ? "Підключено" : "Налаштувати")
                    .font(.caption)
                    .foregroundColor(connected ? .green : .orange)
            }
        }
    }

    var body: some View {
        Form {
            // Wake Word Section
            Section {
                Toggle(isOn: $settingsManager.settings.wakeWordEnabled) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Увімкнути фразу активації")
                        Text("Слухати лише після фрази активації")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                if settingsManager.settings.wakeWordEnabled {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Фраза активації")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        TextField("Привіт, Рей", text: $settingsManager.settings.wakeWord)
                            .autocorrectionDisabled()
                    }
                }
            } header: {
                Text("Активація голосом")
            } footer: {
                if settingsManager.settings.wakeWordEnabled {
                    Text("Скажи «\(settingsManager.settings.wakeWord)» для активації помічника. Він слухає лише після фрази активації, щоб захистити приватність.")
                } else {
                    Text("Фразу активації вимкнено. Застосунок слухатиме постійно, коли активний (як у режимі Gemini Live).")
                }
            }

            // Microphone Section
            Section {
                Toggle(isOn: $settingsManager.settings.preferGlassesMic) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Мікрофон окулярів")
                        Text("Слухати через окуляри, коли вони одягнені")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            } header: {
                Text("Мікрофон")
            } footer: {
                Text("Якщо увімкнено, використовується Bluetooth-мікрофон окулярів, а за їх відсутності — мікрофон телефона. Це збільшує витрати заряду. Вимкни, щоб завжди використовувати мікрофон телефона.")
            }

            // Meeting Notes Section
            Section {
                Picker("Мова", selection: $settingsManager.settings.meetingLanguage) {
                    ForEach(MeetingLanguage.options) { Text($0.name).tag($0.id) }
                }
                Picker("Мікрофон", selection: $settingsManager.settings.meetingMicSource) {
                    ForEach(MeetingMicSource.allCases) { Text($0.displayName).tag($0) }
                }
            } header: {
                Text("Нотатки зустрічей")
            } footer: {
                Text("Скажи «Привіт, Рей, почни запис зустрічі» або натисни кнопку нотаток на головному екрані. Мікрофон телефона чує всю кімнату, а мікрофон окулярів — переважно тебе; під час трансляції камери він не використовується. Аудіо та розпізнаний текст залишаються на телефоні. Для гінді та інших індійських мов модель мовлення завантажується вперше (iOS 26+). Для змішаних мов обирай Hinglish. Підсумок створює обрана модель: Apple Intelligence та Local (MLX) роблять це локально. Grok, Gemini та OpenAI отримують текст транскрипції, навіть якщо запит завершується помилкою; у OpenAI дані надходять на задану базову адресу API або chatgpt.com для входу через підписку. Hermes і OpenClaw не отримують текст: їхні підсумки створює Apple Intelligence, а без нього зберігається лише транскрипція. Хмарний голос (Grok, OpenAI) отримує текст озвученого підсумку. Apple Intelligence формує нотатки гінді англійською.")
            }

            // Conversation Section
            Section {
                Picker("Автозавершення", selection: $settingsManager.settings.conversationTimeout) {
                    Text("15 секунд").tag(TimeInterval(15))
                    Text("30 секунд").tag(TimeInterval(30))
                    Text("1 хвилина").tag(TimeInterval(60))
                    Text("2 хвилини").tag(TimeInterval(120))
                    Text("Ніколи").tag(TimeInterval(0))
                }
            } header: {
                Text("Розмова")
            } footer: {
                Text("Автоматично завершувати розмову після цього періоду тиші.")
            }

            // TTS Voice Section
            Section {
                NavigationLink("Словник українських наголосів") { UkrainianStressSettings() }
                Toggle("Supertonic — український голос", isOn: $supertonicEnabled)
                Button(supertonicDownloading ? "Завантаження…" : "Завантажити модель Supertonic") {
                    supertonicDownloading = true
                    Task {
                        do { try await RaySupertonic.shared.download(); supertonicStatus = "Модель готова" }
                        catch { supertonicStatus = error.localizedDescription }
                        supertonicDownloading = false
                    }
                }.disabled(supertonicDownloading)
                Text(supertonicStatus.isEmpty ? (RaySupertonic.assets.isComplete ? "Модель готова" : "Потрібне одноразове завантаження") : supertonicStatus).font(.caption)
                Picker("Резервний синтез мовлення", selection: $settingsManager.settings.ttsEngine) {
                    ForEach(TTSEngineType.allCases) { engine in
                        Text(engine.displayName).tag(engine)
                    }
                }

                switch settingsManager.settings.ttsEngine {
                case .appleSystem:
                    NavigationLink {
                        VoiceSelectionView()
                    } label: {
                        HStack {
                            Text("Голос Apple")
                            Spacer()
                            Text(selectedVoiceName).foregroundColor(.secondary)
                        }
                    }
                case .kokoro:
                    voiceRow("Голос Kokoro", value: settingsManager.settings.kokoroVoice) {
                        NeuralVoiceListView(
                            engine: .kokoro,
                            title: "Голос Kokoro",
                            selection: $settingsManager.settings.kokoroVoice,
                            voices: KokoroTTSService.voices.map { CloudVoice(id: $0, name: $0, gender: "") },
                            preview: { await KokoroTTSService.shared.speak(NeuralVoiceListView.kokoroSampleText, voice: $0) }
                        )
                    }
                    NavigationLink {
                        KokoroSettingsView()
                    } label: {
                        HStack {
                            Label("Модель Kokoro", systemImage: "waveform")
                            Spacer()
                            Text(KokoroTTSService.shared.isModelReady ? "Готово" : "Завантажити")
                                .font(.caption)
                                .foregroundColor(KokoroTTSService.shared.isModelReady ? .green : .orange)
                        }
                    }
                case .grok:
                    voiceRow("Голос Grok", value: settingsManager.settings.grokVoice.capitalized) {
                        NeuralVoiceListView(
                            engine: .grok,
                            title: "Голос Grok",
                            selection: $settingsManager.settings.grokVoice,
                            loadVoices: { try await CloudTTSService.fetchGrokVoices() },
                            preview: { await CloudTTSService.grok.speak(NeuralVoiceListView.sampleText, voice: $0) }
                        )
                    }
                    accountRow("Акаунт Grok", icon: "bolt", connected: settingsManager.settings.isGrokConfigured) {
                        GrokSettingsView()
                    }
                case .openAI:
                    voiceRow("Голос OpenAI", value: settingsManager.settings.openAITTSVoice.capitalized) {
                        NeuralVoiceListView(
                            engine: .openAI,
                            title: "Голос OpenAI",
                            selection: $settingsManager.settings.openAITTSVoice,
                            voices: CloudTTSService.openAIVoices,
                            preview: { await CloudTTSService.openAI.speak(NeuralVoiceListView.sampleText, voice: $0) }
                        )
                    }
                    accountRow("Ключ API OpenAI", icon: "key", connected: settingsManager.settings.isOpenAIAPIAvailable) {
                        OpenAISettingsView()
                    }
                }
            } header: {
                Text("Голос відповіді")
            } footer: {
                switch settingsManager.settings.ttsEngine {
                case .kokoro:
                    Text("Kokoro — природний локальний нейроголос, офлайн і приватний. Завантаж модель (~600 МБ) у розділі «Модель Kokoro». Українська мова в Kokoro не підтримується.")
                case .grok:
                    Text("Grok — природний хмарний голос xAI. Використовує твій акаунт Grok (SuperGrok або ключ API), відповідає мовою тексту й потребує інтернету. Текст надсилається до xAI для озвучення.")
                case .openAI:
                    Text("Природний хмарний голос OpenAI (\(CloudTTSService.openAITTSModel)). Потрібен ключ API OpenAI з кредитами — підписка ChatGPT не покриває озвучення. Відповіді надсилаються до OpenAI.")
                case .appleSystem:
                    Text("Вбудований системний голос Apple. Для кращої якості завантаж преміум- або покращений голос у налаштуваннях iOS → Доступність → Озвучення вмісту.")
                }
            }

            // Feedback Section
            Section {
                Toggle(isOn: $settingsManager.settings.playActivationSound) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Звук активації")
                        Text("Відтворювати сигнал під час активації")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            } header: {
                Text("Звуковий відгук")
            }

            // Info Section
            Section {
                HStack {
                    Text("Підтримувані фрази")
                    Spacer()
                }

                VStack(alignment: .leading, spacing: 8) {
                    ForEach(samplePhrases, id: \.self) { phrase in
                        HStack {
                            Image(systemName: "quote.bubble")
                                .foregroundColor(.secondary)
                            Text(phrase)
                                .font(.subheadline)
                        }
                    }
                }
                .padding(.vertical, 4)
            } header: {
                Text("Приклади")
            } footer: {
                Text("Розпізнавання підтримує варіанти «Привіт, Рей», «Привіт Рей» та «Окей, Віжн».")
            }
        }
        .navigationTitle("Голосове керування")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Sample Phrases

    private var samplePhrases: [String] {
        let wake = settingsManager.settings.wakeWord
        return [
            "\(wake), яка погода?",
            "\(wake), зроби фото",
            "\(wake), нагадай мені…",
            "\(wake), знайди в інтернеті…"
        ]
    }
}

#Preview {
    NavigationStack {
        VoiceSettingsView()
            .environmentObject(SettingsManager.shared)
    }
}
