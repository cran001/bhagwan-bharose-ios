import SwiftUI

// MARK: - 1. 18 Mahapuranas Library

public struct PuranaLibraryView: View {
    @Environment(\.vrajaPalette) private var palette
    let container: AppContainer

    @State private var selectedGuna: String = "All"
    @State private var countsByPurana: [String: (total: Int, read: Int)] = [:]

    private let gunas = ["All", Purana.gunaSattvic, Purana.gunaRajasic, Purana.gunaTamasic]

    public init(container: AppContainer) {
        self.container = container
    }

    public var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 14) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(gunas, id: \.self) { guna in
                            Button {
                                selectedGuna = guna
                            } label: {
                                Text(guna)
                                    .font(VrajaTypography.labelMedium)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 7)
                                    .background(selectedGuna == guna ? palette.primaryContainer : palette.surfaceContainer)
                                    .foregroundStyle(selectedGuna == guna ? palette.onPrimaryContainer : palette.onSurface)
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 16)
                }

                ForEach(filteredPuranas) { purana in
                    Button {
                        container.router.push(.puranaStoryList(puranaId: purana.id))
                    } label: {
                        VrajaCard {
                            HStack(spacing: 14) {
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(Color(hexString: purana.coverColorHex))
                                    .frame(width: 44, height: 60)
                                    .overlay {
                                        Text(purana.guna.prefix(1))
                                            .font(VrajaTypography.titleMedium)
                                            .fontWeight(.bold)
                                            .foregroundStyle(.white)
                                    }

                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text(purana.title)
                                            .font(VrajaTypography.titleMedium)
                                            .fontWeight(.semibold)
                                            .foregroundStyle(palette.onSurface)
                                        Spacer()
                                        Text(purana.guna)
                                            .font(VrajaTypography.labelSmall)
                                            .foregroundStyle(palette.primary)
                                    }
                                    Text(purana.titleHi)
                                        .font(VrajaTypography.bodySmall)
                                        .foregroundStyle(palette.onSurfaceVariant)
                                    Text(purana.shortDescription)
                                        .font(VrajaTypography.bodySmall)
                                        .foregroundStyle(palette.onSurfaceVariant)
                                        .lineLimit(2)
                                    if let stats = countsByPurana[purana.id] {
                                        Text("\(stats.read)/\(stats.total) stories read")
                                            .font(VrajaTypography.labelSmall)
                                            .foregroundStyle(palette.auspicious)
                                    }
                                }
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 16)
                }
            }
            .padding(.vertical, 12)
        }
        .background(palette.background.ignoresSafeArea())
        .navigationTitle("18 Mahapuranas")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            countsByPurana = await container.puranaRepository.getStoryCountsByPurana()
        }
    }

    private var filteredPuranas: [Purana] {
        if selectedGuna == "All" { return Purana.all }
        return Purana.all.filter { $0.guna == selectedGuna }
    }
}

// MARK: - 2. Stories Inside a Selected Purana

public struct PuranaStoryListView: View {
    @Environment(\.vrajaPalette) private var palette
    let container: AppContainer
    let puranaId: String

    @State private var stories: [PuranaStoryData] = []
    @State private var isLoading: Bool = true

    public init(container: AppContainer, puranaId: String) {
        self.container = container
        self.puranaId = puranaId
    }

    public var body: some View {
        List {
            if isLoading {
                ProgressView()
            } else if stories.isEmpty {
                EmptySanctuaryView(
                    systemImage: "book.closed",
                    title: "Stories Coming Soon",
                    subtitle: "Stories for this Mahapurana will appear once seeded."
                )
            } else {
                ForEach(stories) { story in
                    Button {
                        container.router.push(.puranaStoryReader(storyId: story.id))
                    } label: {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: story.isRead ? "checkmark.circle.fill" : "book.pages")
                                .foregroundStyle(story.isRead ? palette.auspicious : palette.primary)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(story.title)
                                    .font(VrajaTypography.titleSmall)
                                    .foregroundStyle(palette.onSurface)
                                Text(story.summary)
                                    .font(VrajaTypography.bodySmall)
                                    .foregroundStyle(palette.onSurfaceVariant)
                                    .lineLimit(2)
                                Text("\(story.readingMinutes) min • \(story.sourceRef)")
                                    .font(VrajaTypography.labelSmall)
                                    .foregroundStyle(palette.primary)
                            }
                            Spacer()
                            if story.isBookmarked {
                                Image(systemName: "bookmark.fill")
                                    .foregroundStyle(palette.primary)
                            }
                        }
                    }
                    .listRowBackground(palette.surfaceContainer)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(palette.background)
        .navigationTitle(Purana.byId(puranaId)?.title ?? "Purana Stories")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            stories = await container.puranaRepository.getStories(puranaId: puranaId)
            isLoading = false
        }
    }
}

// MARK: - 3. Purana Story Reader

public struct PuranaStoryReaderView: View {
    @Environment(\.vrajaPalette) private var palette
    let container: AppContainer
    let storyId: Int64

    @State private var story: PuranaStoryData? = nil
    @State private var isLoading: Bool = true
    @State private var startTimeMillis: Int64 = Int64(Date().timeIntervalSince1970 * 1000)

    public init(container: AppContainer, storyId: Int64) {
        self.container = container
        self.storyId = storyId
    }

    public var body: some View {
        ScrollView {
            if isLoading {
                LotusLoadingView()
            } else if let story {
                let fontScale = container.preferencesStore.readerFontScale
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(story.puranaTitle.uppercased())
                            .font(VrajaTypography.labelSmall)
                            .fontWeight(.bold)
                            .foregroundStyle(palette.primary)
                        Text(story.title)
                            .font(VrajaTypography.headlineSmall)
                            .foregroundStyle(palette.onBackground)
                        if let titleHi = story.titleHi, !titleHi.isEmpty {
                            Text(titleHi)
                                .font(VrajaTypography.titleMedium)
                                .foregroundStyle(palette.onSurfaceVariant)
                        }
                        Text("\(story.readingMinutes) min read • \(story.sourceRef)")
                            .font(VrajaTypography.labelMedium)
                            .foregroundStyle(palette.onSurfaceVariant)
                    }

                    Divider()

                    Text(story.narrative)
                        .font(.system(size: 17 * fontScale))
                        .foregroundStyle(palette.onBackground)
                        .lineSpacing(6)

                    VrajaCard(backgroundColor: palette.secondaryContainer.opacity(0.45)) {
                        VStack(alignment: .leading, spacing: 6) {
                            Label("Spiritual Teaching", systemImage: "lightbulb.fill")
                                .font(VrajaTypography.titleSmall)
                                .foregroundStyle(palette.primary)
                            Text(story.teaching)
                                .font(.system(size: 15 * fontScale))
                                .foregroundStyle(palette.onSurface)
                                .lineSpacing(4)
                        }
                    }

                    HStack(spacing: 12) {
                        Button {
                            Task {
                                await container.puranaRepository.markStoryRead(id: story.id, isRead: !story.isRead)
                                self.story = await container.puranaRepository.getStory(id: story.id)
                            }
                        } label: {
                            Label(story.isRead ? "Completed" : "Mark as Read", systemImage: story.isRead ? "checkmark.circle.fill" : "circle")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
                .padding(20)
            } else {
                EmptySanctuaryView(
                    systemImage: "book.closed",
                    title: "Story Not Found",
                    subtitle: "Please return to the Purana Library."
                )
            }
        }
        .background(palette.background.ignoresSafeArea())
        .navigationTitle(story?.puranaTitle ?? "Katha")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let story {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        Task {
                            _ = await container.puranaRepository.toggleBookmark(id: story.id)
                            self.story = await container.puranaRepository.getStory(id: story.id)
                        }
                    } label: {
                        Image(systemName: story.isBookmarked ? "bookmark.fill" : "bookmark")
                    }
                    Button {
                        ShareCardRenderer.shareItems(["\(story.title) (\(story.puranaTitle))\n\n\(story.summary)\n\nTeaching: \(story.teaching)"])
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
                }
            }
        }
        .task {
            startTimeMillis = Int64(Date().timeIntervalSince1970 * 1000)
            story = await container.puranaRepository.getStory(id: storyId)
            isLoading = false
        }
        .onDisappear {
            let nowMillis = Int64(Date().timeIntervalSince1970 * 1000)
            let elapsed = max(0, (nowMillis - startTimeMillis) / 1000)
            if elapsed >= 5, let sid = story?.puranaId {
                let start = startTimeMillis
                Task {
                    await container.scriptureRepository.logReadingSession(
                        scriptureId: sid,
                        startTimeMillis: start,
                        durationSeconds: elapsed
                    )
                }
            }
        }
    }
}
