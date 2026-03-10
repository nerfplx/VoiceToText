import SwiftUI
import SwiftData

struct RecordingView: View {
    @Environment(\.modelContext) private var modelContext
    @StateObject private var viewModel: RecordingViewModel
    @AppStorage("app_language") private var appLanguage: String = "en"
    
    init(speechService: SpeechRecognitionService) {
        _viewModel = StateObject(wrappedValue: RecordingViewModel(speechService: speechService))
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.Background()
                
                VStack(spacing: 0) {
                    languageBar
                    
                    ScrollView {
                        VStack(spacing: 24) {
                            waveformSection
                            timerSection
                            transcriptionPreview
                            Spacer(minLength: 40)
                        }
                        .padding(.horizontal)
                        .padding(.top, 16)
                    }
                    
                    controlBar
                }
            }
            .navigationTitle(LocalizedStringKey("tab_record"))
            .navigationBarTitleDisplayMode(.inline)
            .darkNavigationBar()
            .onAppear { viewModel.setContext(modelContext) }
            .sheet(isPresented: $viewModel.isShowingLanguagePicker) {
                LanguagePickerView(selected: $viewModel.selectedLanguage)
            }
            .alert(LocalizedStringKey("error_title"), isPresented: .constant(viewModel.errorMessage != nil)) {
                Button("OK") { viewModel.errorMessage = nil }
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
            .overlay {
                if viewModel.isSaving { savingOverlay }
            }
        }
    }
    
    private var savingOverlay: some View {
        ZStack {
            Color.black.opacity(0.5).ignoresSafeArea()
            VStack(spacing: 12) {
                ProgressView()
                    .scaleEffect(1.2)
                    .tint(.white)
                Text(LocalizedStringKey("saving"))
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(AppTheme.textPrimary)
            }
            .padding(24)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
        }
    }
    
    private var languageBar: some View {
        Button(action: { viewModel.isShowingLanguagePicker = true }) {
            HStack {
                Text(viewModel.selectedLanguage.flagEmoji)
                    .font(.title2)
                Text(viewModel.selectedLanguage.localizedName)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(AppTheme.textPrimary)
                Image(systemName: "chevron.down")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(AppTheme.surface, in: Capsule())
            .overlay(Capsule().strokeBorder(AppTheme.surfaceBorder, lineWidth: 1))
        }
        .padding(.vertical, 8)
        .disabled(viewModel.isRecording || viewModel.isPaused)
    }
    
    private var waveformSection: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24)
                .fill(AppTheme.surface)
                .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(AppTheme.surfaceBorder, lineWidth: 1))
                .frame(height: 130)
            
            if viewModel.isRecording {
                WaveformView(level: viewModel.speechService.audioLevel)
            } else if viewModel.isPaused {
                Image(systemName: "pause.fill")
                    .font(.system(size: 48))
                    .foregroundStyle(.orange.opacity(0.9))
            } else {
                Image(systemName: "waveform")
                    .font(.system(size: 48))
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
    }
    
    private var timerSection: some View {
        HStack(spacing: 8) {
            if viewModel.isRecording {
                Circle()
                    .fill(.red)
                    .frame(width: 10, height: 10)
                    .shadow(color: .red.opacity(0.8), radius: 4)
                    .animation(.easeInOut(duration: 0.6).repeatForever(), value: viewModel.isRecording)
            }
            Text(viewModel.formattedDuration)
                .font(.system(size: 52, weight: .thin, design: .monospaced))
                .foregroundStyle(
                    viewModel.isRecording
                    ? LinearGradient(colors: [.pink, .red], startPoint: .leading, endPoint: .trailing)
                    : viewModel.isPaused
                    ? LinearGradient(colors: [.orange, .yellow], startPoint: .leading, endPoint: .trailing)
                    : LinearGradient(colors: [AppTheme.textSecondary, AppTheme.textSecondary.opacity(0.6)], startPoint: .leading, endPoint: .trailing)
                )
        }
    }
    
    private var transcriptionPreview: some View {
        Group {
            if !viewModel.fullTranscribedText.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Label(LocalizedStringKey("transcription_preview"), systemImage: "text.alignleft")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.textSecondary)
                    
                    Text(viewModel.fullTranscribedText)
                        .font(.body)
                        .foregroundStyle(AppTheme.textPrimary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                        .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(AppTheme.surfaceBorder, lineWidth: 1))
                }
            } else if viewModel.isRecording {
                Text(LocalizedStringKey("listening"))
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
                    .italic()
            }
        }
    }
    
    private var controlBar: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(LinearGradient(colors: [.clear, AppTheme.surfaceBorder], startPoint: .leading, endPoint: .trailing))
                .frame(height: 1)
            
            HStack(spacing: 40) {
                Button(action: viewModel.cancelRecording) {
                    ZStack {
                        Circle()
                            .fill(AppTheme.surface)
                            .frame(width: 52, height: 52)
                        Image(systemName: "xmark")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }
                .disabled(!viewModel.isRecording && !viewModel.isPaused)
                .opacity(!viewModel.isRecording && !viewModel.isPaused ? 0.3 : 1)
                
                mainRecordButton
                
                if viewModel.isRecording || viewModel.isPaused {
                    Button(action: viewModel.stopAndSave) {
                        ZStack {
                            Circle()
                                .fill(LinearGradient(colors: [.green.opacity(0.8), .teal.opacity(0.8)], startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(width: 52, height: 52)
                                .shadow(color: .green.opacity(0.5), radius: 8)
                            Image(systemName: "checkmark")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundStyle(.white)
                        }
                    }
                } else {
                    ZStack {
                        Circle()
                            .fill(AppTheme.surface)
                            .frame(width: 52, height: 52)
                        Image(systemName: "checkmark")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundStyle(AppTheme.textSecondary.opacity(0.4))
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 40)
            .padding(.vertical, 24)
            .background(AppTheme.bottomBarGradient)
        }
        .frame(maxWidth: .infinity)
    }
    
    private var mainRecordButton: some View {
        Button(action: handleMainButton) {
            ZStack {
                Circle()
                    .fill(mainButtonGlow)
                    .frame(width: 88, height: 88)
                    .blur(radius: viewModel.isRecording ? 12 : 6)
                    .opacity(viewModel.isRecording ? 0.6 : 0.3)
                
                Circle()
                    .fill(mainButtonGradient)
                    .frame(width: 76, height: 76)
                    .shadow(color: mainButtonShadow, radius: 12, x: 0, y: 4)
                
                Image(systemName: buttonIcon)
                    .font(.system(size: 30, weight: .semibold))
                    .foregroundStyle(.white)
                    .contentTransition(.symbolEffect(.replace))
            }
        }
        .disabled(!viewModel.speechService.permissionGranted)
    }
    
    private var mainButtonGradient: LinearGradient {
        if viewModel.isRecording {
            return LinearGradient(colors: [.orange, Color(red: 1, green: 0.4, blue: 0.2)], startPoint: .topLeading, endPoint: .bottomTrailing)
        } else if viewModel.isPaused {
            return LinearGradient(colors: [.indigo, .purple], startPoint: .topLeading, endPoint: .bottomTrailing)
        } else {
            return AppTheme.accentGradient
        }
    }
    
    private var mainButtonGlow: Color {
        if viewModel.isRecording { return .orange }
        if viewModel.isPaused { return .indigo }
        return AppTheme.accent
    }
    
    private var mainButtonShadow: Color {
        if viewModel.isRecording { return .orange.opacity(0.6) }
        if viewModel.isPaused { return .indigo.opacity(0.6) }
        return AppTheme.accent.opacity(0.6)
    }
    
    private var buttonIcon: String {
        viewModel.isRecording ? "pause.fill" : "mic.fill"
    }
    
    private func handleMainButton() {
        if viewModel.isRecording {
            viewModel.speechService.pauseRecording()
        } else if viewModel.isPaused {
            viewModel.speechService.resumeRecording()
        } else {
            viewModel.startRecording()
        }
    }
}

struct WaveformView: View {
    let level: Float
    @State private var bars: [CGFloat] = Array(repeating: 0.1, count: 32)
    
    var body: some View {
        HStack(alignment: .center, spacing: 3) {
            ForEach(0..<bars.count, id: \.self) { i in
                RoundedRectangle(cornerRadius: 3)
                    .fill(AppTheme.accentGradient)
                    .frame(width: 4, height: max(4, bars[i] * 90))
                    .opacity(0.7 + Double(bars[i]) * 0.3)
            }
        }
        .onChange(of: level) { _, newValue in
            withAnimation(.easeInOut(duration: 0.08)) {
                bars.removeFirst()
                bars.append(CGFloat(min(1, newValue * 20 + 0.08)))
            }
        }
    }
}
