import PhotosUI
import SwiftUI

// MARK: - 1. Profile Screen

public struct ProfileView: View {
    @Environment(\.vrajaPalette) private var palette
    @State private var viewModel: ProfileViewModel
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var showEditSheet: Bool = false

    private let container: AppContainer

    public init(container: AppContainer) {
        self.container = container
        self._viewModel = State(initialValue: ProfileViewModel(container: container))
    }

    public var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                // Header Avatar & Name
                VrajaCard {
                    VStack(spacing: 12) {
                        PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                            ZStack(alignment: .bottomTrailing) {
                                if let url = viewModel.profile.profilePictureUrl, !url.isEmpty {
                                    KingfisherImageView(urlString: url)
                                        .frame(width: 88, height: 88)
                                        .clipShape(Circle())
                                } else {
                                    Circle()
                                        .fill(palette.primaryContainer.opacity(0.25))
                                        .frame(width: 88, height: 88)
                                        .overlay {
                                            Image(systemName: "person.fill")
                                                .font(.system(size: 36))
                                                .foregroundStyle(palette.primary)
                                        }
                                }
                                if !viewModel.isGuest {
                                    Image(systemName: "camera.circle.fill")
                                        .font(.title3)
                                        .foregroundStyle(palette.primary)
                                        .background(palette.surface, in: Circle())
                                }
                            }
                        }
                        .disabled(viewModel.isGuest)

                        Text(viewModel.profile.spiritualName.isEmpty ? viewModel.profile.fullName : viewModel.profile.spiritualName)
                            .font(VrajaTypography.headlineSmall)
                            .foregroundStyle(palette.onSurface)

                        if !viewModel.profile.city.isEmpty {
                            Label(viewModel.profile.city, systemImage: "mappin.and.ellipse")
                                .font(VrajaTypography.bodySmall)
                                .foregroundStyle(palette.onSurfaceVariant)
                        }

                        if !viewModel.profile.bio.isEmpty {
                            Text(viewModel.profile.bio)
                                .font(VrajaTypography.bodyMedium)
                                .foregroundStyle(palette.onSurfaceVariant)
                                .multilineTextAlignment(.center)
                        }

                        if viewModel.isGuest {
                            Button("Sign In to Sync Cloud Profile") {
                                container.preferencesStore.guestModeEnabled = false
                            }
                            .buttonStyle(.borderedProminent)
                        } else {
                            Button("Edit Profile") {
                                showEditSheet = true
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }

                // Sadhana Statistics Grid
                SacredSectionHeader(title: "Sadhana Insights", subtitle: "Tap any metric for full history")

                HStack(spacing: 10) {
                    statTile(title: "Japa Rounds", value: "\(viewModel.stats.totalJapaRounds)", icon: "circle.dotted.and.circle", type: .japaRounds)
                    statTile(title: "Day Streak", value: "\(viewModel.stats.currentStreak)", icon: "flame.fill", type: .streak)
                    statTile(title: "Chapters / Read", value: "\(viewModel.stats.storiesRead)", icon: "book.fill", type: .readingChapters)
                }

                // Quick Navigation List
                VrajaCard(padding: 6) {
                    VStack(spacing: 0) {
                        navRow(title: "Daily Sadhana Checklist", icon: "checklist", route: .sadhanaTodo)
                        Divider()
                        navRow(title: "Sticky Notes Journal", icon: "note.text", route: .stickyNotes)
                        Divider()
                        navRow(title: "Reminders & Notifications", icon: "bell.badge", route: .reminders)
                        Divider()
                        navRow(title: "Settings & Privacy", icon: "gearshape", route: .settings)
                    }
                }
            }
            .padding(16)
        }
        .background(palette.background.ignoresSafeArea())
        .navigationTitle("Devotee Profile")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    container.router.isDrawerPresented = true
                } label: {
                    Image(systemName: "line.3.horizontal")
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    container.router.push(.settings)
                } label: {
                    Image(systemName: "gearshape")
                }
            }
        }
        .onChange(of: selectedPhotoItem) { _, item in
            Task {
                if let data = try? await item?.loadTransferable(type: Data.self) {
                    await viewModel.uploadProfilePhoto(data)
                }
            }
        }
        .sheet(isPresented: $showEditSheet) {
            NavigationStack {
                Form {
                    Section("Name") {
                        TextField("Full Name", text: $viewModel.profile.fullName)
                        TextField("Spiritual / Initiated Name", text: $viewModel.profile.spiritualName)
                    }
                    Section("Location & Practice") {
                        TextField("City", text: $viewModel.profile.city)
                        TextField("Country", text: $viewModel.profile.country)
                        TextField("Favorite Verse (e.g., BG 18.66)", text: $viewModel.profile.favoriteVerse)
                        TextField("Bio", text: $viewModel.profile.bio, axis: .vertical).lineLimit(3...5)
                    }
                }
                .navigationTitle("Edit Profile")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Cancel") { showEditSheet = false }
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Save") {
                            Task {
                                await viewModel.saveProfileEdits()
                                showEditSheet = false
                            }
                        }
                    }
                }
            }
        }
        .task {
            AnalyticsHelper.trackScreenView("profile")
            await viewModel.load()
        }
    }

    @ViewBuilder
    private func statTile(title: String, value: String, icon: String, type: StatsType) -> some View {
        Button {
            container.router.push(.statsDetail(statsType: type))
        } label: {
            VrajaCard(padding: 12) {
                VStack(spacing: 6) {
                    Image(systemName: icon)
                        .font(.title3)
                        .foregroundStyle(palette.primary)
                    Text(value)
                        .font(VrajaTypography.titleLarge)
                        .fontWeight(.bold)
                        .foregroundStyle(palette.onSurface)
                    Text(title)
                        .font(VrajaTypography.labelSmall)
                        .foregroundStyle(palette.onSurfaceVariant)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func navRow(title: String, icon: String, route: AppRoute) -> some View {
        Button {
            container.router.push(route)
        } label: {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(palette.primary)
                    .frame(width: 28)
                Text(title)
                    .font(VrajaTypography.bodyLarge)
                    .foregroundStyle(palette.onSurface)
                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundStyle(palette.onSurfaceVariant)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 12)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 2. Stats Detail View (30-Day Activity Heatmap & Japa History)

public struct StatsDetailView: View {
    @Environment(\.vrajaPalette) private var palette
    let container: AppContainer
    @State private var selectedTab: StatsType
    @State private var stats: SadhanaStats = SadhanaStats()
    @State private var japaSessions: [JapaSessionData] = []
    @State private var readingSessions: [ReadingSessionData] = []

    public init(container: AppContainer, initialTab: StatsType) {
        self.container = container
        self._selectedTab = State(initialValue: initialTab)
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Picker("Metric", selection: $selectedTab) {
                    Text("Japa").tag(StatsType.japaRounds)
                    Text("Streak").tag(StatsType.streak)
                    Text("Reading").tag(StatsType.readingChapters)
                }
                .pickerStyle(.segmented)

                switch selectedTab {
                case .japaRounds:
                    japaBreakdownSection
                case .streak:
                    streakHeatmapSection
                case .readingChapters:
                    readingBreakdownSection
                }
            }
            .padding(16)
        }
        .background(palette.background.ignoresSafeArea())
        .navigationTitle("Sadhana Analytics")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            async let statsTask = container.sadhanaStatsUseCase.computeStats()
            async let japaTask = container.japaRepository.getAllSessions()
            async let readTask = container.scriptureRepository.getAllReadingSessions()
            stats = await statsTask
            japaSessions = await japaTask
            readingSessions = await readTask
        }
    }

    private var japaBreakdownSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            VrajaCard {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Total Lifetime Japa")
                            .font(VrajaTypography.labelMedium)
                            .foregroundStyle(palette.onSurfaceVariant)
                        Text("\(stats.totalJapaRounds) Rounds")
                            .font(VrajaTypography.headlineSmall)
                            .foregroundStyle(palette.primary)
                    }
                    Spacer()
                    Text("\(stats.totalJapaRounds * 108) beads")
                        .font(VrajaTypography.labelMedium)
                        .foregroundStyle(palette.onSurfaceVariant)
                }
            }

            SacredSectionHeader(title: "Recent Japa Sessions")
            if japaSessions.isEmpty {
                EmptySanctuaryView(
                    systemImage: "circle.dotted.and.circle",
                    title: "No Japa Sessions Yet",
                    subtitle: "Open Shanti Now to begin chanting."
                )
            } else {
                ForEach(japaSessions.prefix(25)) { session in
                    VrajaCard(padding: 12) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(session.rounds) rounds • \(session.beadsRemaining) extra beads")
                                    .font(VrajaTypography.titleSmall)
                                    .foregroundStyle(palette.onSurface)
                                Text(DateTimeUtils.formatMillisToDateString(session.timestamp, dateFormat: "MMM d, h:mm a"))
                                    .font(VrajaTypography.labelSmall)
                                    .foregroundStyle(palette.onSurfaceVariant)
                            }
                            Spacer()
                            if let mood = session.mood {
                                Text(mood)
                                    .font(VrajaTypography.labelSmall)
                                    .foregroundStyle(palette.primary)
                            }
                        }
                    }
                }
            }
        }
    }

    private var streakHeatmapSection: some View {
        let todayEpoch = DateTimeUtils.epochDay(for: Date(), in: .current)
        let last28 = (0..<28).reversed().map { todayEpoch - Int64($0) }

        return VStack(alignment: .leading, spacing: 14) {
            VrajaCard {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Current Streak")
                            .font(VrajaTypography.labelMedium)
                            .foregroundStyle(palette.onSurfaceVariant)
                        Text("\(stats.currentStreak) Days")
                            .font(VrajaTypography.headlineSmall)
                            .foregroundStyle(palette.primary)
                    }
                    Spacer()
                    Text("\(container.preferencesStore.ekadashiGraceRemaining) Grace")
                        .font(VrajaTypography.labelMedium)
                        .foregroundStyle(palette.tertiary)
                }
            }

            VrajaCard {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Last 28 Days Consistency")
                        .font(VrajaTypography.titleSmall)
                        .foregroundStyle(palette.onSurface)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7), spacing: 6) {
                        ForEach(last28, id: \.self) { day in
                            let active = stats.activeEpochDays.contains(day)
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(active ? palette.auspicious : palette.surfaceContainerHigh)
                                .frame(height: 28)
                        }
                    }
                }
            }
        }
    }

    private var readingBreakdownSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            VrajaCard {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Time in Sacred Reading")
                            .font(VrajaTypography.labelMedium)
                            .foregroundStyle(palette.onSurfaceVariant)
                        Text(String(format: "%.1f hours", stats.readingHours))
                            .font(VrajaTypography.headlineSmall)
                            .foregroundStyle(palette.primary)
                    }
                    Spacer()
                    Text("\(stats.storiesRead) stories/verses")
                        .font(VrajaTypography.labelMedium)
                        .foregroundStyle(palette.onSurfaceVariant)
                }
            }

            SacredSectionHeader(title: "Recent Reading Sessions")
            ForEach(readingSessions.prefix(20)) { session in
                VrajaCard(padding: 12) {
                    HStack {
                        Text(session.scriptureId.replacingOccurrences(of: "_", with: " ").capitalized)
                            .font(VrajaTypography.titleSmall)
                            .foregroundStyle(palette.onSurface)
                        Spacer()
                        Text("\(max(1, session.durationSeconds / 60)) min")
                            .font(VrajaTypography.labelMedium)
                            .foregroundStyle(palette.primary)
                    }
                }
            }
        }
    }
}
