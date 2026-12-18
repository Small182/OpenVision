// OpenVision - VoiceAgentView.swift
// Beautiful main voice conversation UI with glassmorphism design.
//
// MVVM: this view only renders state and forwards interactions — every piece of orchestration
// (session lifecycle, command routing, live video, TTS streaming) lives in VoiceAgentViewModel.

import SwiftUI

struct VoiceAgentView: View {
    // MARK: - Environment

    @EnvironmentObject var settingsManager: SettingsManager
    @EnvironmentObject var glassesManager: GlassesManager
    @EnvironmentObject var conversationManager: ConversationManager

    // MARK: - ViewModel

    @StateObject private var viewModel = VoiceAgentViewModel()

    // MARK: - Observed services
    // Only the services whose @Published state the body reacts to directly. They are the same
    // singletons the ViewModel drives — observed here purely so onChange fires.

    @StateObject private var voiceCommandService = VoiceCommandService.shared
    @StateObject private var ttsService = TTSService.shared
    @StateObject private var kokoroTTS = KokoroTTSService.shared
    @StateObject private var grokTTS = CloudTTSService.grok
    @StateObject private var openAITTS = CloudTTSService.openAI
    @StateObject private var supertonicTTS = CloudTTSService.supertonic
    @StateObject private var documentFocus = DocumentFocus.shared
    @StateObject private var meetingNotes = MeetingNotesController.shared

    // MARK: - Body

    var body: some View {
        ZStack {
            // Beautiful animated background
            AnimatedBackground()

            // Particle effects
            ParticleEffect(particleCount: 30)
                .opacity(0.5)

            // Main content — the orb stays vertically centered and STABLE. The transcript is a
            // separate overlay (below) so it can never push the orb around.
            VStack(spacing: 0) {
                topBar
                    .padding(.top, 8)
                // Document-focus pill: visible whenever a document is "open" so the mode is never
                // silently steering answers. Tap to release focus.
                if let doc = documentFocus.activeDocument {
                    HStack(spacing: 6) {
                        Image(systemName: "book.fill").font(.caption2)
                        Text(doc.title).font(.caption.bold()).lineLimit(1)
                        Image(systemName: "xmark.circle.fill").font(.caption2).opacity(0.7)
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Color.indigo.opacity(0.8)))
                    .padding(.top, 8)
                    .onTapGesture { documentFocus.deactivate() }
                    .transition(.opacity)
                }
                if meetingNotes.isActive {
                    meetingBanner
                        .padding(.top, 8)
                        .transition(.opacity)
                } else if meetingNotes.summarizingID != nil {
                    HStack(spacing: 6) {
                        ProgressView().tint(.white).scaleEffect(0.7)
                        Text("Створення нотаток зустрічі…").font(.caption.bold())
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Color.black.opacity(0.55)))
                    .padding(.top, 8)
                    .transition(.opacity)
                }
                if settingsManager.settings.showTranscripts && (!chatMessages.isEmpty || !viewModel.userTranscript.isEmpty || !viewModel.aiTranscript.isEmpty || viewModel.agentState == .thinking) {
                    transcriptArea
                        .frame(maxHeight: .infinity)
                    centerContent
                        .scaleEffect(0.55)
                        .frame(height: 175)
                } else {
                    Spacer()
                    centerContent
                    Spacer()
                }
            }

            // Error overlay
            if let error = viewModel.errorMessage {
                errorOverlay(error)
            }
        }
        // Animate the state text and the transcript's appear/disappear only — NOT every streamed
        // token (the old .spring on userTranscript/aiTranscript sprang the whole view and jostled
        // the orb on every word).
        .animation(.easeInOut(duration: 0.3), value: viewModel.agentState)
        .animation(.easeInOut(duration: 0.35), value: viewModel.userTranscript.isEmpty)
        .animation(.easeInOut(duration: 0.35), value: viewModel.aiTranscript.isEmpty)
        .onAppear { viewModel.onAppear() }
        .onDisappear { viewModel.onDisappear() }
        .task {
            await viewModel.requestSpeechAuthorization()
        }
        // Observe TTS state changes
        .onChange(of: ttsService.isSpeaking) { isSpeaking in
            viewModel.ttsSpeakingChanged(isSpeaking)
        }
        .onChange(of: kokoroTTS.isSpeaking) { speaking in
            viewModel.neuralSpeakingChanged(speaking)
        }
        .onChange(of: grokTTS.isSpeaking) { _, speaking in
            viewModel.neuralSpeakingChanged(speaking)
        }
        .onChange(of: openAITTS.isSpeaking) { _, speaking in
            viewModel.neuralSpeakingChanged(speaking)
        }
        .onChange(of: supertonicTTS.isSpeaking) { _, speaking in
            viewModel.neuralSpeakingChanged(speaking)
        }
        // Control thinking sound based on agent state
        .onChange(of: viewModel.agentState) { newState in
            viewModel.agentStateChanged(newState)
        }
        // Observe VoiceCommandService state changes
        .onChange(of: voiceCommandService.state) { newState in
            viewModel.voiceStateChanged(newState)
        }
    }

    // MARK: - Top Bar

    private var topBar: some View {
        HStack {
            // AI Backend status (or Live Video indicator)
            if viewModel.isLiveVideoMode {
                HStack(spacing: 6) {
                    Circle()
                        .fill(.red)
                        .frame(width: 10, height: 10)
                        .overlay(
                            Circle()
                                .stroke(.red.opacity(0.5), lineWidth: 2)
                                .scaleEffect(1.5)
                        )

                    Text("НАЖИВО")
                        .font(.caption.bold())
                        .foregroundColor(.white)

                    Image(systemName: "video.fill")
                        .font(.caption)
                        .foregroundColor(.white)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    Capsule()
                        .fill(.red.opacity(0.8))
                )
            } else {
                StatusPill(
                    status: settingsManager.settings.backendDisplayName,
                    color: viewModel.agentState == .idle ? .gray : Theme.accent,
                    isConnected: viewModel.agentState != .idle && viewModel.agentState != .connecting
                )
            }

            Spacer()

            // Transient "Збережено у Фото" / failure status after a recording finishes.
            if let status = viewModel.recordingStatus {
                Text(status)
                    .font(.caption.bold())
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(.black.opacity(0.55)))
                    .transition(.opacity)
            }

            // Meeting notes: transcribe on the phone, summarise at the end.
            Button {
                viewModel.toggleMeetingNotes()
            } label: {
                Image(systemName: meetingNotes.isActive ? "stop.circle.fill" : "note.text")
                    .font(.title2)
                    .foregroundColor(meetingNotes.isActive ? .orange : Theme.accent)
                    .padding(.horizontal, 4)
            }
            .accessibilityLabel(meetingNotes.isActive ? "Зупинити запис зустрічі" : "Почати запис зустрічі")

            // POV recording toggle (glasses video + as-heard audio → Photos).
            if glassesManager.isRegistered {
                Button {
                    viewModel.toggleRecording()
                } label: {
                    Image(systemName: viewModel.isRecording ? "stop.circle.fill" : "record.circle")
                        .font(.title2)
                        .foregroundColor(viewModel.isRecording ? .red : Theme.accent)
                        .padding(.horizontal, 4)
                }
                .accessibilityLabel(viewModel.isRecording ? "Зупинити запис" : "Записати відео від першої особи")
            }

            // Glasses status
            HStack(spacing: 8) {
                Image(systemName: "eyeglasses")
                    .foregroundColor(glassesManager.isRegistered ? Theme.accent : .gray)

                if glassesManager.isStreaming {
                    Circle()
                        .fill(.red)
                        .frame(width: 8, height: 8)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                Capsule()
                    .fill(.ultraThinMaterial)
                    .overlay(
                        Capsule()
                            .stroke(Color.white.opacity(0.1), lineWidth: 1)
                    )
            )
        }
        .padding(.horizontal)
    }

    // MARK: - Meeting banner

    /// Elapsed time, the words being transcribed now, and a Stop button.
    private var meetingBanner: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Circle().fill(.orange).frame(width: 8, height: 8)
                Text("Запис нотаток").font(.caption.bold())
                if let started = meetingNotes.startedAt {
                    TimelineView(.periodic(from: started, by: 1)) { context in
                        Text(MeetingNotesLogic.clock(context.date.timeIntervalSince(started)))
                            .font(.caption.monospacedDigit())
                            .opacity(0.8)
                    }
                }
                Spacer()
                Button("Зупинити") { viewModel.toggleMeetingNotes() }
                    .font(.caption.bold())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Color.orange))
            }
            Text(meetingNotes.statusLine
                 ?? (meetingNotes.liveLine.isEmpty
                     ? "Слухаю… скажи \(MeetingNotesLogic.stopHint(localeID: settingsManager.settings.meetingLanguage)), щоб завершити."
                     : meetingNotes.liveLine))
                .font(.caption)
                .lineLimit(2)
                .truncationMode(.head)
                .opacity(0.85)
        }
        .foregroundColor(.white)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 14).fill(.ultraThinMaterial))
        .padding(.horizontal)
        .accessibilityElement(children: .contain)
    }

    // MARK: - Center Content

    /// Map the agent state to the orb's visual mode.
    private var orbMode: SwirlOrb.Mode {
        switch viewModel.agentState {
        case .listening: return .listening
        case .speaking: return .speaking
        case .thinking, .toolRunning, .connecting: return .thinking
        case .idle, .liveVideo: return .idle
        }
    }

    private var centerContent: some View {
        VStack(spacing: 28) {
            // Heading / status prompt
            Group {
                if viewModel.agentState == .liveVideo {
                    VStack(spacing: 6) {
                        Text(settingsManager.settings.backendDisplayName)
                            .font(.headline)
                            .foregroundColor(Theme.heading)
                        Text("Скажи «зупини відео», щоб вийти")
                            .font(.caption)
                            .foregroundColor(Theme.textSecondary)
                    }
                } else if viewModel.agentState == .idle && settingsManager.settings.wakeWordEnabled {
                    VStack(spacing: 8) {
                        Text("Що я бачу?")
                            .font(.system(size: 30, weight: .bold, design: .rounded))
                            .foregroundColor(Theme.heading)
                        if viewModel.isVoiceReady {
                            Text("Скажи «\(settingsManager.settings.wakeWord)» або натисни на сферу")
                                .font(.subheadline)
                                .foregroundColor(Theme.textSecondary)
                        } else {
                            HStack(spacing: 8) {
                                ProgressView().tint(Theme.accent).scaleEffect(0.8)
                                Text("Підготовка голосу…")
                                    .font(.subheadline)
                                    .foregroundColor(Theme.textSecondary)
                            }
                        }
                    }
                }
            }
            .transition(.opacity)

            // The assistant identity: swirling emerald orb (tap to start/stop a session)
            SwirlOrb(mode: orbMode, size: 250)
                .onTapGesture { viewModel.toggleSession() }

            Button { Task { await viewModel.saveGlassesPhoto() } } label: {
                Label("Зробити фото", systemImage: "camera")
                    .font(.subheadline.weight(.medium))
            }
            .buttonStyle(.bordered)


            // Tool status
            if let tool = viewModel.currentToolName, viewModel.agentState == .toolRunning {
                ToolStatusView(toolName: tool, isRunning: true)
                    .transition(.scale.combined(with: .opacity))
            }
        }
    }

    // MARK: - Transcript Area

    // Bubbles float directly over the background (no outer card box — the old GlassCard wrapper
    // was a mostly-empty gray slab).
    private var chatMessages: [Message] {
        (conversationManager.currentConversation?.messages ?? []).filter { $0.role == .user || $0.role == .assistant }
    }

    private var transcriptArea: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 12) {
                    ForEach(chatMessages) { message in
                        chatBubble(message.content, user: message.role == .user)
                    }
                    if viewModel.isLiveVideoMode, !viewModel.userTranscript.isEmpty,
                       chatMessages.last(where: { $0.role == .user })?.content != viewModel.userTranscript {
                        chatBubble(viewModel.userTranscript, user: true)
                    }
                    if !viewModel.aiTranscript.isEmpty,
                       chatMessages.last?.role == .user || (viewModel.isLiveVideoMode && chatMessages.last?.content != viewModel.aiTranscript) {
                        chatBubble(viewModel.aiTranscript, user: false)
                    }
                    if viewModel.agentState == .thinking {
                        ProgressView().tint(Theme.accent)
                    }
                    Color.clear.frame(height: 1).id("chat-bottom")
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .onAppear { proxy.scrollTo("chat-bottom", anchor: .bottom) }
            .onChange(of: chatMessages.count) { _, _ in
                withAnimation(.easeOut(duration: 0.2)) { proxy.scrollTo("chat-bottom", anchor: .bottom) }
            }
            .onChange(of: viewModel.aiTranscript) { _, _ in
                proxy.scrollTo("chat-bottom", anchor: .bottom)
            }
        }
    }

    private func chatBubble(_ content: String, user: Bool) -> some View {
        HStack {
            if user { Spacer(minLength: 40) }
            Text(content)
                .font(.body)
                .foregroundStyle(user ? Color.white : Theme.textPrimary)
                .padding(12)
                .background(user ? Theme.accent : Theme.bgElevated, in: RoundedRectangle(cornerRadius: 17))
                .textSelection(.enabled)
            if !user { Spacer(minLength: 40) }
        }
    }

    // MARK: - Error Overlay

    private func errorOverlay(_ message: String) -> some View {
        VStack {
            Spacer()

            HStack {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundColor(.orange)

                Text(message)
                    .font(.subheadline)
                    .foregroundColor(.white)

                Spacer()

                Button {
                    viewModel.errorMessage = nil
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.white.opacity(0.6))
                }
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.red.opacity(0.8))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color.white.opacity(0.2), lineWidth: 1)
                    )
            )
            .padding(.horizontal)
            .padding(.bottom, 150)
        }
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }
}

#Preview {
    VoiceAgentView()
        .environmentObject(SettingsManager.shared)
        .environmentObject(GlassesManager.shared)
        .preferredColorScheme(.dark)
}
