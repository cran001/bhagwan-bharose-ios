import StoreKit
import SwiftUI

public struct HomeView: View {
    @Environment(\.vrajaPalette) private var palette
    @Environment(\.requestReview) private var requestReview

    @State private var viewModel: HomeViewModel
    @State private var selectedVerseDetail: DailyVerse? = nil

    private let container: AppContainer

    private let feedFilters = ["All", "Srimad Bhagavatam", "Vishnu", "Krishna", "Shiva", "Saved"]

    public init(container: AppContainer) {
        self.container = container
        self._viewModel = State(initialValue: HomeViewModel(container: container))
    }

    public var body: some View {
        ZStack(alignment: .bottomTrailing) {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 18) {
                    // 1. Greeting & Streak Banner
                    greetingHeader
                        .padding(.horizontal, 16)

                    // 2. Sadhana Stories Row
                    SadhanaStoriesRow(
                        todayRounds: todayJapaProgress,
                        targetRounds: container.preferencesStore.japaTargetRounds,
                        completedTasksCount: viewModel.sadhanaProgress.filter(\.isCompleted).count,
                        totalTasksCount: viewModel.sadhanaProgress.count,
                        brahmaMuhurta: viewModel.brahmaMuhurtaWindow,
                        onTapJapa: { container.router.fullScreenShantiMode = .japa },
                        onTapTodo: { container.router.push(.sadhanaTodo) },
                        onTapCalendar: { container.router.selectedTab = .calendar },
                        onTapDarshan: { container.router.push(.vrajaGallery(selectionMode: nil)) },
                        onTapNames: { container.router.push(.krishnaNames108) },
                        onTapNotes: { container.router.push(.stickyNotes) }
                    )

                    // 3. Verse of the Day
                    if let verse = viewModel.dailyVerse {
                        verseOfTheDayCard(verse)
                            .padding(.horizontal, 16)
                    }

                    // 4. Today's Vaishnava Events / Upcoming Highlight
                    todayCalendarHighlightSection
                        .padding(.horizontal, 16)

                    // 5. Katha & Purana Feed
                    kathaFeedSection
                }
                .padding(.top, 8)
                .padding(.bottom, 88)
            }
            .refreshable {
                await viewModel.loadHomeData(forceRefresh: true)
            }
            .background(palette.background.ignoresSafeArea())

            // Floating Shanti Now Sanctuary Button
            Button {
                container.router.fullScreenShantiMode = .japa
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "hands.and.sparkles.fill")
                        .symbolRenderingMode(.hierarchical)
                    Text("Shanti Now")
                        .font(VrajaTypography.labelLarge)
                        .fontWeight(.semibold)
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .background(palette.primaryContainer)
                .foregroundStyle(palette.onPrimaryContainer)
                .clipShape(Capsule())
                .shadow(color: .black.opacity(0.18), radius: 8, y: 4)
            }
            .padding(.trailing, 18)
            .padding(.bottom, 16)
        }
        .navigationTitle("Vraja Home")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    container.router.isDrawerPresented = true
                } label: {
                    Image(systemName: "line.3.horizontal")
                        .foregroundStyle(palette.onBackground)
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    container.router.push(.statsDetail(statsType: .streak))
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "flame.fill")
                            .foregroundStyle(palette.primary)
                        Text("\(viewModel.stats.currentStreak)")
                            .font(VrajaTypography.labelLarge)
                            .fontWeight(.bold)
                            .foregroundStyle(palette.onBackground)
                    }
                }
            }
        }
        .task {
            AnalyticsHelper.trackScreenView("home")
            await viewModel.loadHomeData()
            maybePromptForReview()
        }
        .sheet(item: Binding(
            get: { selectedVerseDetail.map { DailyVerseSheetWrapper(verse: $0) } },
            set: { selectedVerseDetail = $0?.verse }
        )) { wrapper in
            dailyVerseSheet(wrapper.verse)
        }
    }

    private var todayJapaProgress: Int {
        viewModel.sadhanaProgress
            .first { $0.task.completionType == SadhanaCompletionType.measuredJapa }?
            .completedValue ?? 0
    }

    private var greetingHeader: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(viewModel.greetingText)
                .font(VrajaTypography.headlineSmall)
                .foregroundStyle(palette.onBackground)
            HStack(spacing: 12) {
                Label("\(viewModel.stats.totalJapaRounds) Rounds", systemImage: "circle.dotted.and.circle")
                    .font(VrajaTypography.labelMedium)
                    .foregroundStyle(palette.onSurfaceVariant)
                if container.preferencesStore.ekadashiGraceRemaining > 0 {
                    Label("\(container.preferencesStore.ekadashiGraceRemaining) Grace Shield", systemImage: "shield.checkered")
                        .font(VrajaTypography.labelMedium)
                        .foregroundStyle(palette.tertiary)
                }
            }
        }
    }

    @ViewBuilder
    private func verseOfTheDayCard(_ verse: DailyVerse) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("VERSE OF THE DAY")
                    .font(VrajaTypography.labelSmall)
                    .fontWeight(.bold)
                    .foregroundStyle(Color(hex: 0xFFE082))
                Spacer()
                Text(verse.reference)
                    .font(VrajaTypography.labelMedium)
                    .foregroundStyle(.white.opacity(0.9))
            }

            if !verse.sanskrit.isEmpty {
                Text(verse.sanskrit)
                    .font(VrajaTypography.sanskrit(size: 17))
                    .foregroundStyle(.white)
                    .lineLimit(3)
                    .multilineTextAlignment(.leading)
            }

            Text(verse.translation)
                .font(VrajaTypography.bodyMedium)
                .foregroundStyle(.white.opacity(0.95))
                .lineLimit(4)
                .multilineTextAlignment(.leading)

            HStack {
                Text("— \(verse.scriptureTitle)")
                    .font(VrajaTypography.labelMedium)
                    .foregroundStyle(Color(hex: 0xFFE082))
                Spacer()
                Button {
                    AnalyticsHelper.trackShareCardGenerated(kind: "daily_verse")
                    if let image = ShareCardRenderer.renderVerseCard(verse: verse) {
                        ShareCardRenderer.shareItems([image, "\(verse.reference) — \(verse.translation)"])
                    }
                } label: {
                    Image(systemName: "square.and.arrow.up")
                        .font(.subheadline)
                        .foregroundStyle(.white)
                        .padding(6)
                }
            }
        }
        .padding(18)
        .background(
            LinearGradient(
                colors: [VrajaColors.verseGradientTop, VrajaColors.verseGradientMid, VrajaColors.verseGradientBottom],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: VrajaShapes.large, style: .continuous))
        .contentShape(Rectangle())
        .onTapGesture {
            selectedVerseDetail = verse
        }
    }

    private var todayCalendarHighlightSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SacredSectionHeader(
                title: viewModel.todayEvents.isEmpty ? "Upcoming Sacred Days" : "Today's Sacred Observances",
                actionTitle: "Full Calendar",
                onAction: { container.router.selectedTab = .calendar }
            )

            let eventsToShow = viewModel.todayEvents.isEmpty ? Array(viewModel.upcomingEvents.prefix(2)) : viewModel.todayEvents
            if eventsToShow.isEmpty {
                VrajaCard {
                    Text("No upcoming observances cached yet. Pull to refresh or open Calendar.")
                        .font(VrajaTypography.bodyMedium)
                        .foregroundStyle(palette.onSurfaceVariant)
                }
            } else {
                ForEach(eventsToShow) { event in
                    Button {
                        container.router.push(.eventDetail(kind: event.eventType, id: "\(event.id)"))
                    } label: {
                        VrajaCard {
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack(spacing: 6) {
                                        Text(event.eventType.uppercased())
                                            .font(VrajaTypography.labelSmall)
                                            .fontWeight(.bold)
                                            .foregroundStyle(palette.primary)
                                        Text("• \(DateTimeUtils.formatMillisToDateString(event.dateMillis, displayInUTC: true))")
                                            .font(VrajaTypography.labelSmall)
                                            .foregroundStyle(palette.onSurfaceVariant)
                                    }
                                    Text(event.eventName)
                                        .font(VrajaTypography.titleSmall)
                                        .foregroundStyle(palette.onSurface)
                                        .multilineTextAlignment(.leading)
                                    if !event.description.isEmpty {
                                        Text(event.description)
                                            .font(VrajaTypography.bodySmall)
                                            .foregroundStyle(palette.onSurfaceVariant)
                                            .lineLimit(2)
                                            .multilineTextAlignment(.leading)
                                    }
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundStyle(palette.onSurfaceVariant)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var kathaFeedSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SacredSectionHeader(
                title: "Daily Sacred Kathas",
                subtitle: "Stories from the 18 Mahapuranas",
                actionTitle: "All Puranas",
                onAction: { container.router.push(.puranaLibrary) }
            )
            .padding(.horizontal, 16)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(feedFilters, id: \.self) { filter in
                        Button {
                            viewModel.selectedCategoryFilter = filter
                        } label: {
                            Text(filter)
                                .font(VrajaTypography.labelMedium)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 7)
                                .background(
                                    viewModel.selectedCategoryFilter == filter
                                    ? palette.primaryContainer
                                    : palette.surfaceContainer
                                )
                                .foregroundStyle(
                                    viewModel.selectedCategoryFilter == filter
                                    ? palette.onPrimaryContainer
                                    : palette.onSurface
                                )
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
            }

            if viewModel.isLoading {
                LotusLoadingView(message: "Preparing daily Kathas...")
                    .padding(.vertical, 24)
            } else if viewModel.filteredFeed.isEmpty {
                EmptySanctuaryView(
                    systemImage: "book.closed",
                    title: "No Matching Stories",
                    subtitle: "Try switching back to All to explore all 18 Mahapuranas."
                )
            } else {
                ForEach(viewModel.filteredFeed) { item in
                    kathaCard(item)
                        .padding(.horizontal, 16)
                }
            }
        }
    }

    @ViewBuilder
    private func kathaCard(_ item: StoryFeedItem) -> some View {
        VrajaCard(padding: 0) {
            VStack(alignment: .leading, spacing: 0) {
                if let img = item.imageUrl {
                    KingfisherImageView(urlString: img)
                        .frame(height: 150)
                        .clipped()
                }
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(item.puranaTitle.uppercased())
                            .font(VrajaTypography.labelSmall)
                            .fontWeight(.bold)
                            .foregroundStyle(Color(hexString: item.puranaColorHex))
                        Spacer()
                        Text("\(item.readingMinutes) min read")
                            .font(VrajaTypography.labelSmall)
                            .foregroundStyle(palette.onSurfaceVariant)
                    }

                    Text(item.title)
                        .font(VrajaTypography.titleMedium)
                        .fontWeight(.semibold)
                        .foregroundStyle(palette.onSurface)

                    Text(item.summary)
                        .font(VrajaTypography.bodyMedium)
                        .foregroundStyle(palette.onSurfaceVariant)
                        .lineLimit(3)

                    HStack(spacing: 16) {
                        Button("Read Story") {
                            AnalyticsHelper.trackFeedStoryOpened(title: item.title)
                            container.router.push(.puranaStoryReader(storyId: item.storyId))
                        }
                        .font(VrajaTypography.labelLarge)
                        .foregroundStyle(palette.primary)

                        Spacer()

                        Button {
                            viewModel.toggleAppreciate(item)
                        } label: {
                            Image(systemName: viewModel.isAppreciated(item) ? "hands.clap.fill" : "hands.clap")
                                .foregroundStyle(viewModel.isAppreciated(item) ? palette.primary : palette.onSurfaceVariant)
                        }

                        Button {
                            Task { await viewModel.toggleStoryBookmark(item) }
                        } label: {
                            Image(systemName: item.isBookmarked ? "bookmark.fill" : "bookmark")
                                .foregroundStyle(item.isBookmarked ? palette.primary : palette.onSurfaceVariant)
                        }

                        Button {
                            ShareCardRenderer.shareItems(["\(item.title) (\(item.puranaTitle))\n\n\(item.summary)"])
                        } label: {
                            Image(systemName: "square.and.arrow.up")
                                .foregroundStyle(palette.onSurfaceVariant)
                        }
                    }
                    .padding(.top, 4)
                }
                .padding(16)
            }
        }
    }

    @ViewBuilder
    private func dailyVerseSheet(_ verse: DailyVerse) -> some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(verse.reference)
                        .font(VrajaTypography.labelLarge)
                        .foregroundStyle(palette.primary)
                    Text(verse.sanskrit)
                        .font(VrajaTypography.sanskrit(size: 21))
                        .foregroundStyle(palette.onBackground)
                    if !verse.transliteration.isEmpty {
                        Text(verse.transliteration)
                            .font(VrajaTypography.transliteration(size: 16))
                            .foregroundStyle(palette.onSurfaceVariant)
                    }
                    Divider()
                    Text(verse.translation)
                        .font(VrajaTypography.bodyLarge)
                        .foregroundStyle(palette.onBackground)
                    if !verse.reflection.isEmpty {
                        VrajaCard {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Reflection")
                                    .font(VrajaTypography.titleSmall)
                                    .foregroundStyle(palette.primary)
                                Text(verse.reflection)
                                    .font(VrajaTypography.bodyMedium)
                                    .foregroundStyle(palette.onSurface)
                            }
                        }
                    }
                }
                .padding(20)
            }
            .background(palette.background)
            .navigationTitle(verse.scriptureTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Open Scripture") {
                        let ref = verse
                        selectedVerseDetail = nil
                        container.router.push(.verseReader(scriptureId: ref.scriptureId, chapterNum: ref.chapter))
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { selectedVerseDetail = nil }
                }
            }
        }
    }

    private func maybePromptForReview() {
        let key = "last_review_prompt_streak"
        let last = UserDefaults.standard.integer(forKey: key)
        if viewModel.stats.currentStreak >= 3 && last < 3 {
            UserDefaults.standard.set(viewModel.stats.currentStreak, forKey: key)
            requestReview()
        }
    }
}

private struct DailyVerseSheetWrapper: Identifiable {
    let id = UUID()
    let verse: DailyVerse
}
