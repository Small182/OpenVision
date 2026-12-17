// OpenVision - AppleIntelligenceSettingsView.swift
// Status screen for the on-device Apple Foundation Models backend. No key or download —
// just shows whether Apple Intelligence is available on this device.

import SwiftUI

struct AppleIntelligenceSettingsView: View {
    @ObservedObject private var apple = AppleFoundationService.shared
    @State private var status: String?   // nil = available

    var body: some View {
        Form {
            Section {
                HStack {
                    Image(systemName: status == nil ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                        .foregroundStyle(status == nil ? .green : .orange)
                    Text(status == nil ? "Готово" : "Недоступно")
                        .foregroundStyle(status == nil ? .green : .orange)
                }
                if let status {
                    Text(status).font(.caption).foregroundStyle(.secondary)
                }
            } header: {
                Text("Стан")
            } footer: {
                Text("Локальна модель Apple — приватна, працює офлайн, без завантаження та витрат на API. Потрібен iOS 26+ і пристрій з Apple Intelligence (iPhone 15 Pro або новіший).")
            }

            Section {
                Label("Приватно й локально — дані не залишають телефон", systemImage: "lock.fill")
                Label("Без завантаження кількох ГБ — керується iOS", systemImage: "internaldrive")
                Label("Лише текст — запити до камери використовують хмарну модель", systemImage: "text.bubble")
            } header: {
                Text("Про застосунок")
            } footer: {
                Text("Підтримує ті самі голосові команди, що й локальна Gemma: розпізнавання облич та пошук в інтернеті з локальною маршрутизацією.")
            }
        }
        .navigationTitle("Apple Intelligence")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { status = apple.availabilityMessage }
    }
}

#Preview {
    NavigationStack { AppleIntelligenceSettingsView() }
}
