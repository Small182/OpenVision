// OpenVision - MemoriesView.swift
// AI memories management (key-value pairs)

import SwiftUI

struct MemoriesView: View {
    // MARK: - Environment

    @EnvironmentObject var settingsManager: SettingsManager

    // MARK: - State

    @State private var selectedMemory: (key: String, value: String)?
    @State private var showingEditor: Bool = false
    @State private var showingDeleteConfirmation: Bool = false
    @State private var memoryToDelete: String?

    // MARK: - Body

    var body: some View {
        List {
            if settingsManager.settings.memories.isEmpty {
                Section {
                    VStack(spacing: 12) {
                        Image(systemName: "brain")
                            .font(.largeTitle)
                            .foregroundColor(.secondary)

                        Text("Спогадів ще немає")
                            .font(.headline)

                        Text("Додай спогади вручну, щоб ШІ мав інформацію про тебе.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 32)
                }
            } else {
                Section {
                    ForEach(sortedMemoryKeys, id: \.self) { key in
                        Button {
                            selectedMemory = (key: key, value: settingsManager.settings.memories[key] ?? "")
                            showingEditor = true
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(key)
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                    .foregroundColor(.primary)

                                Text(settingsManager.settings.memories[key] ?? "")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                    .lineLimit(2)
                            }
                            .padding(.vertical, 4)
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) {
                                memoryToDelete = key
                                showingDeleteConfirmation = true
                            } label: {
                                Label("Видалити", systemImage: "trash")
                            }
                        }
                    }
                } header: {
                    Text("Збережені спогади")
                } footer: {
                    Text("Спогадів: \(settingsManager.settings.memories.count)")
                }
            }
        }
        .navigationTitle("Памʼять")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    selectedMemory = nil
                    showingEditor = true
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $showingEditor) {
            MemoryEditorView(
                existingKey: selectedMemory?.key,
                existingValue: selectedMemory?.value ?? ""
            )
        }
        .confirmationDialog(
            "Видалити спогад",
            isPresented: $showingDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Видалити", role: .destructive) {
                if let key = memoryToDelete {
                    settingsManager.deleteMemory(key: key)
                }
            }
            Button("Скасувати", role: .cancel) {}
        } message: {
            if let key = memoryToDelete {
                Text("Справді видалити «\(key)»?")
            }
        }
    }

    // MARK: - Computed Properties

    private var sortedMemoryKeys: [String] {
        settingsManager.settings.memories.keys.sorted()
    }
}

// MARK: - Memory Editor View

struct MemoryEditorView: View {
    // MARK: - Environment

    @EnvironmentObject var settingsManager: SettingsManager
    @Environment(\.dismiss) private var dismiss

    // MARK: - Properties

    let existingKey: String?
    let existingValue: String

    // MARK: - State

    @State private var key: String = ""
    @State private var value: String = ""
    @State private var showingDeleteConfirmation: Bool = false

    var isNewMemory: Bool { existingKey == nil }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Ключ")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        TextField("user_name", text: $key)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                            .disabled(!isNewMemory)
                    }
                } header: {
                    Text("Ідентифікатор")
                } footer: {
                    Text("Короткий ідентифікатор (наприклад, user_name, favorite_color)")
                }

                Section {
                    TextEditor(text: $value)
                        .frame(minHeight: 100)
                } header: {
                    Text("Значення")
                } footer: {
                    Text("Інформація для запамʼятовування")
                }

                if !isNewMemory {
                    Section {
                        Button(role: .destructive) {
                            showingDeleteConfirmation = true
                        } label: {
                            HStack {
                                Spacer()
                                Label("Видалити спогад", systemImage: "trash")
                                Spacer()
                            }
                        }
                    }
                }
            }
            .navigationTitle(isNewMemory ? "Новий спогад" : "Редагувати спогад")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Зберегти") {
                        saveMemory()
                        dismiss()
                    }
                    .disabled(key.isEmpty || value.isEmpty)
                }

                ToolbarItem(placement: .cancellationAction) {
                    Button("Скасувати") {
                        dismiss()
                    }
                }
            }
            .onAppear {
                key = existingKey ?? ""
                value = existingValue
            }
            .confirmationDialog(
                "Видалити спогад",
                isPresented: $showingDeleteConfirmation,
                titleVisibility: .visible
            ) {
                Button("Видалити", role: .destructive) {
                    if let existingKey {
                        settingsManager.deleteMemory(key: existingKey)
                    }
                    dismiss()
                }
                Button("Скасувати", role: .cancel) {}
            } message: {
                Text("Справді видалити цей спогад?")
            }
        }
    }

    // MARK: - Methods

    private func saveMemory() {
        let trimmedKey = key.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedValue = value.trimmingCharacters(in: .whitespacesAndNewlines)

        if let existingKey, existingKey != trimmedKey {
            // Key was renamed
            settingsManager.renameMemory(oldKey: existingKey, newKey: trimmedKey)
        }

        settingsManager.setMemory(key: trimmedKey, value: trimmedValue)
        settingsManager.saveNow()
    }
}

#Preview {
    NavigationStack {
        MemoriesView()
            .environmentObject(SettingsManager.shared)
    }
}
