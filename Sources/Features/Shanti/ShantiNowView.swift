import SwiftUI

private struct MantraOfDayItem: Decodable {
    let day: String
    let mantra: String
    let transliteration: String
    let meaning: String
    let deity: String
    let story: String
}

/// Peaceful Meditation Sanctuary supporting 108-bead Japa Counter, 4-4-4-4 Guided Breathing + Mantra,
/// and Live Choghadiya/Muhurta window ("Shanti Now"), matching Android's ShantiNowScreen.
public struct ShantiNowView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.vrajaPalette) private var palette

    @State private var selectedMode: MeditateMode
    @State private var japaVM: JapaViewModel
    @State private var manualRoundsToAdd: Int = 1
    @State private var showManualSheet: Bool = false

    // Guided Box Breathing State (4-4-4-4 seconds)
    @State private var isBreathingActive: Bool = false
    @State private var breathPhaseIndex: Int = 0
    @State private var breathSecondsLeft: Int = 4
    @State private var breathCyclesCompleted: Int = 0
    @State private var dailyMantra: MantraOfDayItem? = nil

    private let container: AppContainer
    private let isPushed: Bool
    private let breathPhases = ["Inhale", "Hold", "Exhale", "Rest"]

    public init(container: AppContainer, initialMode: MeditateMode = .japa, isPushed: Bool = false) {
        self.container = container
        self._selectedMode = State(initialValue: initialMode)
        self._japaVM = State(initialValue: JapaViewModel(container: container))
        self.isPushed = isPushed
    }

    public var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Sanctuary Mode", selection: $selectedMode) {
                    Text("Japa Mala").tag(MeditateMode.japa)
                    Text("Guided Breath").tag(MeditateMode.guided)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 20)
                .padding(.vertical, 10)

                if selectedMode == .japa {
                    japaCounterContent
                } else {
                    guidedBreathingContent
                }
            }
            .background(palette.background.ignoresSafeArea())
            .navigationTitle("Shanti Sanctuary")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if !isPushed {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Close") { dismiss() }
                    }
                }
                if selectedMode == .japa {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            showManualSheet = true
                        } label: {
                            Label("Log Manual", systemImage: "plus.circle")
                        }
                    }
                }
            }
            .sheet(isPresented: $showManualSheet) {
                NavigationStack {
                    Form {
                        Stepper("Rounds completed: \(manualRoundsToAdd)", value: $manualRoundsToAdd, in: 1...108)
                    }
                    .navigationTitle("Log Completed Rounds")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .topBarLeading) {
                            Button("Cancel") { showManualSheet = false }
                        }
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Save") {
                                Task {
                                    await japaVM.logManualRounds(manualRoundsToAdd)
                                    showManualSheet = false
                                }
                            }
                        }
                    }
                }
            }
            .task {
                AnalyticsHelper.trackScreenView("shanti_now")
                await japaVM.load()
                loadTodayMantra()
            }
        }
    }

    private var japaCounterContent: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Daily Goal Progress
                HStack(spacing: 16) {
                    VrajaCard {
                        VStack(spacing: 4) {
                            Text("\(japaVM.todayRounds) / \(japaVM.targetRounds)")
                                .font(VrajaTypography.titleLarge)
                                .fontWeight(.bold)
                                .foregroundStyle(palette.primary)
                            Text("Today's Rounds")
                                .font(VrajaTypography.labelSmall)
                                .foregroundStyle(palette.onSurfaceVariant)
                        }
                        .frame(maxWidth: .infinity)
                    }

                    VrajaCard {
                        VStack(spacing: 4) {
                            Text("\(japaVM.sessionRounds)")
                                .font(VrajaTypography.titleLarge)
                                .fontWeight(.bold)
                                .foregroundStyle(palette.auspicious)
                            Text("This Session")
                                .font(VrajaTypography.labelSmall)
                                .foregroundStyle(palette.onSurfaceVariant)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding(.horizontal, 20)

                // Maha-Mantra Guide Card
                Text("Hare Krishna Hare Krishna, Krishna Krishna Hare Hare\nHare Rama Hare Rama, Rama Rama Hare Hare")
                    .font(VrajaTypography.transliteration(size: 14))
                    .foregroundStyle(palette.onSurfaceVariant)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)

                // Large Interactive 108-Bead Tap Ring
                Button {
                    japaVM.tapBead()
                } label: {
                    ZStack {
                        Circle()
                            .stroke(palette.outlineVariant, lineWidth: 14)
                            .frame(width: 230, height: 230)

                        Circle()
                            .trim(from: 0, to: CGFloat(japaVM.currentBead) / 108.0)
                            .stroke(palette.primary, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                            .frame(width: 230, height: 230)
                            .animation(.easeOut(duration: 0.15), value: japaVM.currentBead)

                        VStack(spacing: 6) {
                            Text("\(japaVM.currentBead)")
                                .font(.system(size: 56, weight: .bold, design: .rounded))
                                .foregroundStyle(palette.onBackground)
                            Text("of 108 beads")
                                .font(VrajaTypography.labelMedium)
                                .foregroundStyle(palette.onSurfaceVariant)
                            Text("Tap to chant")
                                .font(VrajaTypography.labelSmall)
                                .foregroundStyle(palette.primary)
                                .padding(.top, 2)
                        }
                    }
                }
                .buttonStyle(.plain)
                .padding(.vertical, 8)

                // Mood & Controls
                HStack(spacing: 12) {
                    Picker("Mood", selection: $japaVM.selectedMood) {
                        ForEach(japaVM.moods, id: \.self) { mood in
                            Text(mood).tag(mood)
                        }
                    }
                    .pickerStyle(.menu)

                    Toggle("Haptics", isOn: $japaVM.hapticsEnabled)
                        .labelsHidden()
                    Text("Haptics")
                        .font(VrajaTypography.labelMedium)
                        .foregroundStyle(palette.onSurfaceVariant)
                }
                .padding(.horizontal, 24)

                if let toast = japaVM.savedToast {
                    Text(toast)
                        .font(VrajaTypography.labelMedium)
                        .foregroundStyle(palette.auspicious)
                }

                HStack(spacing: 14) {
                    Button("Reset Bead") {
                        japaVM.resetCurrentBeads()
                    }
                    .buttonStyle(.bordered)

                    Button("Save Session") {
                        Task { await japaVM.saveSession() }
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(japaVM.sessionRounds == 0 && japaVM.currentBead == 0)
                }
                .padding(.horizontal, 20)
            }
            .padding(.vertical, 12)
        }
    }

    private var guidedBreathingContent: some View {
        ScrollView {
            VStack(spacing: 24) {
                Text("4-4-4-4 Box Breathing")
                    .font(VrajaTypography.headlineSmall)
                    .foregroundStyle(palette.onBackground)

                ZStack {
                    let isExpanded = breathPhaseIndex == 0 || breathPhaseIndex == 1
                    Circle()
                        .fill(palette.tertiary.opacity(0.18))
                        .frame(width: isBreathingActive && isExpanded ? 220 : 150, height: isBreathingActive && isExpanded ? 220 : 150)
                        .animation(.easeInOut(duration: 3.8), value: breathPhaseIndex)

                    Circle()
                        .stroke(palette.tertiary, lineWidth: 3)
                        .frame(width: 170, height: 170)

                    VStack(spacing: 6) {
                        Text(isBreathingActive ? breathPhases[breathPhaseIndex] : "Ready")
                            .font(VrajaTypography.titleLarge)
                            .fontWeight(.semibold)
                            .foregroundStyle(palette.onBackground)
                        Text(isBreathingActive ? "\(breathSecondsLeft)s" : "Tap Start")
                            .font(VrajaTypography.headlineMedium)
                            .foregroundStyle(palette.tertiary)
                    }
                }
                .frame(height: 240)

                Button(isBreathingActive ? "Pause Breathing" : "Begin Guided Breathing") {
                    isBreathingActive.toggle()
                    if isBreathingActive {
                        breathPhaseIndex = 0
                        breathSecondsLeft = 4
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(palette.tertiary)

                if breathCyclesCompleted > 0 {
                    Text("\(breathCyclesCompleted) mindful cycle(s) completed")
                        .font(VrajaTypography.labelMedium)
                        .foregroundStyle(palette.auspicious)
                }

                if let mantra = dailyMantra {
                    VrajaCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("TODAY'S MEDITATION MANTRA (\(mantra.deity.uppercased()))")
                                .font(VrajaTypography.labelSmall)
                                .fontWeight(.bold)
                                .foregroundStyle(palette.primary)
                            Text(mantra.mantra)
                                .font(VrajaTypography.sanskrit(size: 18))
                                .foregroundStyle(palette.onSurface)
                            Text(mantra.transliteration)
                                .font(VrajaTypography.transliteration(size: 14))
                                .foregroundStyle(palette.onSurfaceVariant)
                            Text(mantra.meaning)
                                .font(VrajaTypography.bodyMedium)
                                .foregroundStyle(palette.onSurface)
                        }
                    }
                    .padding(.horizontal, 20)
                }
            }
            .padding(.vertical, 20)
        }
        .task(id: isBreathingActive) {
            guard isBreathingActive else { return }
            while isBreathingActive && !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                guard isBreathingActive && !Task.isCancelled else { break }
                if breathSecondsLeft > 1 {
                    breathSecondsLeft -= 1
                } else {
                    breathSecondsLeft = 4
                    breathPhaseIndex = (breathPhaseIndex + 1) % breathPhases.count
                    if breathPhaseIndex == 0 {
                        breathCyclesCompleted += 1
                    }
                }
            }
        }
    }

    private func loadTodayMantra() {
        let items = (try? BundleAssetLoader.decodeJSON([MantraOfDayItem].self, named: "mantra_cycle.json")) ?? []
        guard !items.isEmpty else { return }
        let weekdayIndex = max(0, Calendar.current.component(.weekday, from: Date()) - 1)
        dailyMantra = items[weekdayIndex % items.count]
    }
}
