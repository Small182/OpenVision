// OpenVision - MainTabView.swift
// Main tab navigation: Voice Agent, Meetings, History, Settings

import SwiftUI

struct MainTabView: View {
    // MARK: - Environment

    @EnvironmentObject var settingsManager: SettingsManager
    @EnvironmentObject var glassesManager: GlassesManager
    @EnvironmentObject var conversationManager: ConversationManager

    // MARK: - State

    @State private var selectedTab: Tab = .voice

    // MARK: - Tab Enum

    enum Tab: String, CaseIterable {
        case voice = "Голос"
        case meetings = "Зустрічі"
        case history = "Історія"
        case settings = "Налаштування"

        var icon: String {
            switch self {
            case .voice: return "waveform.circle.fill"
            case .meetings: return "note.text"
            case .history: return "clock.fill"
            case .settings: return "gearshape.fill"
            }
        }

        var selectedIcon: String {
            switch self {
            case .voice: return "waveform.circle.fill"
            case .meetings: return "note.text"
            case .history: return "clock.fill"
            case .settings: return "gearshape.fill"
            }
        }
    }

    // MARK: - Body

    var body: some View {
        TabView(selection: $selectedTab) {
            // Voice Agent Tab
            VoiceAgentView()
                .tabItem {
                    Label(Tab.voice.rawValue, systemImage: Tab.voice.icon)
                }
                .tag(Tab.voice)

            // Meetings Tab
            MeetingsView()
                .tabItem {
                    Label(Tab.meetings.rawValue, systemImage: Tab.meetings.icon)
                }
                .tag(Tab.meetings)

            // History Tab
            ConversationListView()
                .tabItem {
                    Label(Tab.history.rawValue, systemImage: Tab.history.icon)
                }
                .tag(Tab.history)

            // Settings Tab
            SettingsView()
                .tabItem {
                    Label(Tab.settings.rawValue, systemImage: Tab.settings.icon)
                }
                .tag(Tab.settings)
        }
        .tint(Theme.accent)
        .onAppear {
            let appearance = UITabBarAppearance()
            appearance.configureWithOpaqueBackground()
            appearance.backgroundColor = .systemBackground
            let accent = UIColor(Theme.accent)
            for layout in [appearance.stackedLayoutAppearance, appearance.inlineLayoutAppearance, appearance.compactInlineLayoutAppearance] {
                layout.normal.iconColor = .secondaryLabel
                layout.normal.titleTextAttributes = [.foregroundColor: UIColor.secondaryLabel]
                layout.selected.iconColor = accent
                layout.selected.titleTextAttributes = [.foregroundColor: accent]
            }
            UITabBar.appearance().tintColor = accent
            UITabBar.appearance().standardAppearance = appearance
            UITabBar.appearance().scrollEdgeAppearance = appearance
        }
    }
}

#Preview {
    MainTabView()
        .environmentObject(SettingsManager.shared)
        .environmentObject(GlassesManager.shared)
        .environmentObject(ConversationManager.shared)
        .preferredColorScheme(.dark)
}
