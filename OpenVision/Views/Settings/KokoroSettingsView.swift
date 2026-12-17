// OpenVision - KokoroSettingsView.swift
// Download / manage the on-device Kokoro neural-TTS model.

import SwiftUI

struct KokoroSettingsView: View {
    @ObservedObject private var kokoro = KokoroTTSService.shared
    @State private var isDownloading = false
    @State private var downloadError: String?
    @State private var modelSizeBytes: Int64 = 0

    private var sizeText: String {
        ByteCountFormatter.string(fromByteCount: modelSizeBytes, countStyle: .file)
    }

    var body: some View {
        Form {
            Section {
                HStack {
                    Image(systemName: kokoro.isModelReady ? "checkmark.seal.fill" : "arrow.down.circle")
                        .foregroundStyle(kokoro.isModelReady ? .green : .orange)
                    Text(kokoro.isModelReady ? "Модель готова" : "Не завантажено")
                        .foregroundStyle(kokoro.isModelReady ? .green : .primary)
                }
            } header: {
                Text("Стан")
            } footer: {
                Text("Kokoro-82M — локальний нейроголос Apple MLX, приватний та офлайн після завантаження (~600 МБ). Краще працює з Apple Intelligence або коли локальна Gemma не завантажена, щоб залишити запас памʼяті. Українську мову Kokoro не підтримує.")
            }

            Section {
                if isDownloading {
                    VStack(alignment: .leading, spacing: 8) {
                        ProgressView(value: kokoro.downloadProgress)
                        Text("Завантаження… \(Int(kokoro.downloadProgress * 100))%")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                } else {
                    Button {
                        download()
                    } label: {
                        Label(kokoro.isModelReady ? "Завантажити модель повторно" : "Завантажити модель", systemImage: "arrow.down.circle")
                    }
                }
                if let downloadError {
                    Text(downloadError).font(.caption).foregroundStyle(.red)
                }
            } header: {
                Text("Модель")
            } footer: {
                Text("Під час завантаження залиш застосунок відкритим і використовуй Wi-Fi. Голоси завантажуються автоматично під час першого використання.")
            }

            if modelSizeBytes > 0 && !isDownloading {
                Section {
                    Button(role: .destructive) {
                        kokoro.deleteModel()
                        modelSizeBytes = 0
                    } label: {
                        HStack {
                            Label("Видалити модель Kokoro", systemImage: "trash")
                            Spacer()
                            Text(sizeText).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                } footer: {
                    Text("Видаляє модель і завантажені голоси, звільняючи місце. Можна завантажити повторно будь-коли.")
                }
            }
        }
        .navigationTitle("Голос Kokoro")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { modelSizeBytes = KokoroTTSService.downloadedSizeBytes() }
    }

    private func download() {
        downloadError = nil
        isDownloading = true
        Task {
            do {
                try await kokoro.downloadModel { _ in }
                modelSizeBytes = KokoroTTSService.downloadedSizeBytes()
            } catch {
                downloadError = error.localizedDescription
            }
            isDownloading = false
        }
    }
}

#Preview {
    NavigationStack { KokoroSettingsView() }
}
