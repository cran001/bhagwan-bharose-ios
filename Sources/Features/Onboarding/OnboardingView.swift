import SwiftUI

/// Multi-step onboarding flow (Language -> Sanctuary Intro -> Practice Focus -> Notifications -> Location)
/// matching Android's OnboardingScreen + StartRouteDecision parity.
public struct OnboardingView: View {
    @Environment(\.vrajaPalette) private var palette
    @Bindable var container: AppContainer

    @State private var currentPage: Int = 0
    @State private var selectedLanguage: AppLanguage = .english
    @State private var displayName: String = ""
    @State private var selectedFocus: String = "Balanced"
    @State private var isFinishing: Bool = false

    private let focuses = [
        ("Balanced", "Balanced Daily Sadhana", "sun.max.fill", "Daily Gita reading, Japa rounds, and Vaishnava Ekadashi reminders."),
        ("Chanting", "Mantra & Japa Meditation", "circle.dotted.and.circle", "108-bead mala focus with quiet Shanti Now breathing sanctuary."),
        ("Scripture", "Gita & Purana Immersion", "book.pages.fill", "Verse-by-verse Sanskrit study with Acharya purports and Purana Kathas.")
    ]

    public init(container: AppContainer) {
        self.container = container
    }

    public var body: some View {
        VStack(spacing: 0) {
            // Top bar with step dots + skip option after language selection
            HStack {
                Text("Step \(currentPage + 1) of 4")
                    .font(VrajaTypography.labelMedium)
                    .foregroundStyle(palette.onSurfaceVariant)
                Spacer()
                if currentPage > 0 && currentPage < 3 {
                    Button("Skip") {
                        completeOnboarding()
                    }
                    .font(VrajaTypography.labelLarge)
                    .foregroundStyle(palette.primary)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)

            TabView(selection: $currentPage) {
                languagePage.tag(0)
                nameAndFocusPage.tag(1)
                notificationsPage.tag(2)
                locationPage.tag(3)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .animation(.easeInOut(duration: 0.25), value: currentPage)

            // Bottom Primary CTA
            VStack(spacing: 12) {
                HStack(spacing: 8) {
                    ForEach(0..<4, id: \.self) { index in
                        Capsule()
                            .fill(index == currentPage ? palette.primary : palette.outlineVariant)
                            .frame(width: index == currentPage ? 24 : 8, height: 8)
                    }
                }

                Button {
                    handleNextTapped()
                } label: {
                    HStack {
                        Spacer()
                        Text(currentPage == 3 ? "Enter Sanctuary" : "Continue")
                            .font(VrajaTypography.labelLarge)
                            .fontWeight(.semibold)
                        Spacer()
                    }
                    .padding(.vertical, 14)
                    .background(palette.primaryContainer)
                    .foregroundStyle(palette.onPrimaryContainer)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .disabled(isFinishing)
            }
            .padding(20)
        }
        .background(palette.background.ignoresSafeArea())
        .onAppear {
            if let existing = AppLanguage.fromTag(container.preferencesStore.appLanguage) {
                selectedLanguage = existing
            } else {
                selectedLanguage = AppLanguage.matchingSystem()
            }
            displayName = container.preferencesStore.onboardingDisplayName
        }
    }

    private var languagePage: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Radhe Radhe 🙏")
                        .font(VrajaTypography.headlineLarge)
                        .foregroundStyle(palette.primary)
                    Text("Choose your sanctuary language")
                        .font(VrajaTypography.headlineSmall)
                        .foregroundStyle(palette.onBackground)
                    Text("You can change this anytime in Settings.")
                        .font(VrajaTypography.bodyMedium)
                        .foregroundStyle(palette.onSurfaceVariant)
                }
                .padding(.top, 16)

                ForEach(AppLanguage.allCases) { lang in
                    Button {
                        selectedLanguage = lang
                        container.preferencesStore.appLanguage = lang.tag
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(lang.endonym)
                                    .font(VrajaTypography.titleMedium)
                                    .foregroundStyle(palette.onSurface)
                                Text(lang.englishName)
                                    .font(VrajaTypography.bodySmall)
                                    .foregroundStyle(palette.onSurfaceVariant)
                            }
                            Spacer()
                            Image(systemName: selectedLanguage == lang ? "checkmark.circle.fill" : "circle")
                                .font(.title3)
                                .foregroundStyle(selectedLanguage == lang ? palette.primary : palette.outline)
                        }
                        .padding(16)
                        .background(selectedLanguage == lang ? palette.secondaryContainer.opacity(0.6) : palette.surfaceContainer)
                        .clipShape(RoundedRectangle(cornerRadius: VrajaShapes.medium, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: VrajaShapes.medium, style: .continuous)
                                .stroke(selectedLanguage == lang ? palette.primary : palette.outlineVariant, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(20)
        }
    }

    private var nameAndFocusPage: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Personalize Your Sanctuary")
                        .font(VrajaTypography.headlineSmall)
                        .foregroundStyle(palette.onBackground)
                    Text("How may the sanctuary greet you each morning?")
                        .font(VrajaTypography.bodyMedium)
                        .foregroundStyle(palette.onSurfaceVariant)
                }
                .padding(.top, 16)

                TextField("Your name or spiritual name (optional)", text: $displayName)
                    .textFieldStyle(.plain)
                    .padding(14)
                    .background(palette.surfaceContainer)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(palette.outlineVariant, lineWidth: 1)
                    )

                Text("Primary Focus")
                    .font(VrajaTypography.titleSmall)
                    .foregroundStyle(palette.onBackground)

                ForEach(focuses, id: \.0) { item in
                    Button {
                        selectedFocus = item.0
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: item.2)
                                .font(.title2)
                                .foregroundStyle(palette.primary)
                                .frame(width: 36)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(item.1)
                                    .font(VrajaTypography.titleSmall)
                                    .foregroundStyle(palette.onSurface)
                                Text(item.3)
                                    .font(VrajaTypography.bodySmall)
                                    .foregroundStyle(palette.onSurfaceVariant)
                            }
                            Spacer()
                            if selectedFocus == item.0 {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(palette.primary)
                            }
                        }
                        .padding(14)
                        .background(selectedFocus == item.0 ? palette.secondaryContainer.opacity(0.6) : palette.surfaceContainer)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(selectedFocus == item.0 ? palette.primary : palette.outlineVariant, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(20)
        }
    }

    private var notificationsPage: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: "bell.badge.fill")
                .font(.system(size: 56))
                .foregroundStyle(palette.primary)
            Text("Timely Ekadashi & Parana Alerts")
                .font(VrajaTypography.headlineSmall)
                .foregroundStyle(palette.onBackground)
                .multilineTextAlignment(.center)
            Text("Receive gentle morning reminders on Ekadashi days, auspicious Parana fasting-break windows, and Mangal Arati bells.")
                .font(VrajaTypography.bodyLarge)
                .foregroundStyle(palette.onSurfaceVariant)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12)

            Button("Allow Notifications") {
                Task {
                    let granted = await NotificationManager.shared.requestAuthorization()
                    container.preferencesStore.permissionOnboardingComplete = true
                    if granted {
                        await container.scheduleLocalReminders()
                    }
                    withAnimation { currentPage = 3 }
                }
            }
            .buttonStyle(.bordered)
            .tint(palette.primary)
            Spacer()
        }
        .padding(24)
    }

    private var locationPage: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: "location.north.circle.fill")
                .font(.system(size: 56))
                .foregroundStyle(palette.tertiary)
            Text("Accurate Local Panchang & Sunrise")
                .font(VrajaTypography.headlineSmall)
                .foregroundStyle(palette.onBackground)
                .multilineTextAlignment(.center)
            Text("Brahma Muhurta, Choghadiya, Ekadashi fasting, and Parana timings depend on sunrise at your exact city. Coordinates stay private on your device.")
                .font(VrajaTypography.bodyLarge)
                .foregroundStyle(palette.onSurfaceVariant)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12)

            Button("Enable Location for Panchang") {
                Task {
                    let authorized = await container.locationService.requestWhenInUseAuthorization()
                    container.preferencesStore.locationConsentEnabled = authorized
                    if authorized {
                        _ = await container.calendarSyncRepository.syncCalendarData(forceRefresh: true)
                    }
                    completeOnboarding()
                }
            }
            .buttonStyle(.bordered)
            .tint(palette.tertiary)
            Spacer()
        }
        .padding(24)
    }

    private func handleNextTapped() {
        switch currentPage {
        case 0:
            container.preferencesStore.appLanguage = selectedLanguage.tag
            AnalyticsHelper.trackOnboardingStarted()
            currentPage = 1
        case 1:
            let sanitized = InputSanitizer.sanitizeDisplayName(displayName)
            container.preferencesStore.onboardingDisplayName = sanitized
            currentPage = 2
        case 2:
            container.preferencesStore.permissionOnboardingComplete = true
            currentPage = 3
        default:
            completeOnboarding()
        }
    }

    private func completeOnboarding() {
        isFinishing = true
        container.preferencesStore.appLanguage = selectedLanguage.tag
        container.preferencesStore.onboardingDisplayName = InputSanitizer.sanitizeDisplayName(displayName)
        container.preferencesStore.permissionOnboardingComplete = true
        container.preferencesStore.onboardingCompleted = true
        isFinishing = false
    }
}

/// Standalone Settings -> App Language picker screen.
public struct LanguageSelectionView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.vrajaPalette) private var palette
    @Bindable var container: AppContainer

    public init(container: AppContainer) {
        self.container = container
    }

    public var body: some View {
        List {
            ForEach(AppLanguage.allCases) { lang in
                Button {
                    container.preferencesStore.appLanguage = lang.tag
                    dismiss()
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(lang.endonym)
                                .font(VrajaTypography.titleMedium)
                                .foregroundStyle(palette.onSurface)
                            Text(lang.englishName)
                                .font(VrajaTypography.bodySmall)
                                .foregroundStyle(palette.onSurfaceVariant)
                        }
                        Spacer()
                        if container.preferencesStore.appLanguage == lang.tag {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(palette.primary)
                        }
                    }
                }
                .listRowBackground(palette.surfaceContainer)
            }
        }
        .scrollContentBackground(.hidden)
        .background(palette.background)
        .navigationTitle("App Language")
        .navigationBarTitleDisplayMode(.inline)
    }
}
