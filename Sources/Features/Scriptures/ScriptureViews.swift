import SwiftUI

// MARK: - 1. Scripture Library Main Screen

public struct ScriptureLibraryView: View {
    @Environment(\.vrajaPalette) private var palette
    @State private var viewModel: ScriptureLibraryViewModel
    private let container: AppContainer

    public init(container: AppContainer) {
        self.container = container
        self._viewModel = State(initialValue: ScriptureLibraryViewModel(container: container))
    }

    public var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 16) {
                Picker("Section", selection: $viewModel.selectedTabSegment) {
                    Text("Sanctuary").tag(0)
                    Text("Hub Packs").tag(1)
                    Text("Bookmarks").tag(2)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16)

                if !viewModel.searchQuery.isEmpty {
                    searchResultsSection
                } else {
                    switch viewModel.selectedTabSegment {
                    case 0:
                        sanctuaryLibraryContent
                    case 1:
                        hubCatalogueContent
                    default:
                        bookmarksContent
                    }
                }
            }
            .padding(.vertical, 12)
        }
        .background(palette.background.ignoresSafeArea())
        .searchable(text: $viewModel.searchQuery, prompt: "Search Sanskrit, IAST, or translation...")
        .onChange(of: viewModel.searchQuery) { _, _ in
            Task { await viewModel.runSearch() }
        }
        .onChange(of: viewModel.selectedTabSegment) { _, newValue in
            if newValue == 1 {
                Task { await viewModel.loadRemoteHub() }
            }
        }
        .navigationTitle("Sacred Library")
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
                    container.router.push(.attribution)
                } label: {
                    Image(systemName: "info.circle")
                }
            }
        }
        .task {
            AnalyticsHelper.trackScreenView("scriptures")
            await viewModel.load()
        }
    }

    private var sanctuaryLibraryContent: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Core Books Grid / List
            SacredSectionHeader(title: "Vedic & Vaishnava Scriptures", subtitle: "Complete offline Sanskrit + purports")
                .padding(.horizontal, 16)

            ForEach(ScriptureBook.allBooks) { book in
                Button {
                    openBook(book)
                } label: {
                    VrajaCard {
                        HStack(spacing: 14) {
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(Color(hexString: book.coverColorHex))
                                .frame(width: 44, height: 60)
                                .overlay {
                                    Image(systemName: "book.closed.fill")
                                        .foregroundStyle(.white)
                                }

                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text(book.title)
                                        .font(VrajaTypography.titleMedium)
                                        .fontWeight(.semibold)
                                        .foregroundStyle(palette.onSurface)
                                    if !book.isAvailable {
                                        Text("SOON")
                                            .font(VrajaTypography.labelSmall)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(palette.outlineVariant)
                                            .clipShape(Capsule())
                                    }
                                }
                                Text(book.subtitle)
                                    .font(VrajaTypography.bodySmall)
                                    .foregroundStyle(palette.primary)
                                Text(book.shortDescription)
                                    .font(VrajaTypography.bodySmall)
                                    .foregroundStyle(palette.onSurfaceVariant)
                                    .lineLimit(2)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundStyle(palette.onSurfaceVariant)
                        }
                    }
                }
                .buttonStyle(.plain)
                .disabled(!book.isAvailable)
                .padding(.horizontal, 16)
            }

            // Downloaded Hub Books
            if !viewModel.downloadedScriptures.isEmpty {
                SacredSectionHeader(title: "Downloaded Texts")
                    .padding(.horizontal, 16)

                ForEach(viewModel.downloadedScriptures) { item in
                    VrajaCard {
                        HStack {
                            Button {
                                container.router.push(.scriptureChapter(scriptureId: item.scriptureId, cantoNum: nil))
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(item.title)
                                        .font(VrajaTypography.titleSmall)
                                        .foregroundStyle(palette.onSurface)
                                    if let desc = item.description {
                                        Text(desc)
                                            .font(VrajaTypography.bodySmall)
                                            .foregroundStyle(palette.onSurfaceVariant)
                                            .lineLimit(2)
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .buttonStyle(.plain)

                            Button(role: .destructive) {
                                Task { await viewModel.removeDownloadedBook(item.scriptureId) }
                            } label: {
                                Image(systemName: "trash")
                                    .foregroundStyle(palette.error)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                }
            }

            // Quick Links: 18 Mahapuranas, Sadhana Paths, 108 Names
            SacredSectionHeader(title: "Katha & Spiritual Guides")
                .padding(.horizontal, 16)

            VStack(spacing: 10) {
                quickLinkCard(title: "18 Mahapuranas", subtitle: "Sacred stories & teachings across Sattvic, Rajasic & Tamasic Puranas", icon: "books.vertical.fill", route: .puranaLibrary)
                quickLinkCard(title: "108 Names of Sri Krishna", subtitle: "Ashtottara Shatanamavali with stories & meanings", icon: "sparkles", route: .krishnaNames108)
                quickLinkCard(title: "Guided Sadhana Paths", subtitle: "Structured chapter reading plans", icon: "map.fill", route: .sadhanaPaths)
            }
            .padding(.horizontal, 16)
        }
    }

    @ViewBuilder
    private func quickLinkCard(title: String, subtitle: String, icon: String, route: AppRoute) -> some View {
        Button {
            container.router.push(route)
        } label: {
            VrajaCard {
                HStack(spacing: 12) {
                    Image(systemName: icon)
                        .font(.title3)
                        .foregroundStyle(palette.primary)
                        .frame(width: 32)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(VrajaTypography.titleSmall)
                            .foregroundStyle(palette.onSurface)
                        Text(subtitle)
                            .font(VrajaTypography.bodySmall)
                            .foregroundStyle(palette.onSurfaceVariant)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .foregroundStyle(palette.onSurfaceVariant)
                }
            }
        }
        .buttonStyle(.plain)
    }

    private var hubCatalogueContent: some View {
        VStack(alignment: .leading, spacing: 12) {
            SacredSectionHeader(title: "Vraja Content Hub", subtitle: "Download additional offline scripture packs")
                .padding(.horizontal, 16)

            if viewModel.isLoadingHub {
                LotusLoadingView(message: "Fetching Hub catalogue...")
            } else if viewModel.remoteCatalogue.isEmpty {
                EmptySanctuaryView(
                    systemImage: "icloud.and.arrow.down",
                    title: "Catalogue Unavailable",
                    subtitle: "Connect to the internet and pull to load downloadable scripture packs.",
                    actionTitle: "Retry"
                ) {
                    Task { await viewModel.loadRemoteHub() }
                }
            } else {
                let downloadedIds = Set(viewModel.downloadedScriptures.map(\.scriptureId))
                ForEach(viewModel.remoteCatalogue) { hub in
                    VrajaCard {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(hub.title)
                                    .font(VrajaTypography.titleSmall)
                                    .foregroundStyle(palette.onSurface)
                                Text("\(hub.verseCount) verses • \(hub.category ?? "Scripture")")
                                    .font(VrajaTypography.labelSmall)
                                    .foregroundStyle(palette.primary)
                                if let desc = hub.description {
                                    Text(desc)
                                        .font(VrajaTypography.bodySmall)
                                        .foregroundStyle(palette.onSurfaceVariant)
                                        .lineLimit(2)
                                }
                            }
                            Spacer()
                            if downloadedIds.contains(hub.id) {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(palette.auspicious)
                            } else if viewModel.downloadingIds.contains(hub.id) {
                                ProgressView()
                            } else {
                                Button("Download") {
                                    Task { await viewModel.downloadHubBook(hub) }
                                }
                                .buttonStyle(.borderedProminent)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                }
            }
        }
    }

    private var bookmarksContent: some View {
        VStack(alignment: .leading, spacing: 12) {
            if viewModel.bookmarkedVerses.isEmpty {
                EmptySanctuaryView(
                    systemImage: "bookmark",
                    title: "No Bookmarked Verses",
                    subtitle: "Tap the bookmark icon while reading any shloka to save it for daily reflection."
                )
            } else {
                ForEach(viewModel.bookmarkedVerses) { verse in
                    Button {
                        container.router.push(.verseSwipeReader(scriptureId: verse.scriptureId, initialVerseId: verse.id))
                    } label: {
                        VrajaCard {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text(verse.verseRef)
                                        .font(VrajaTypography.labelMedium)
                                        .foregroundStyle(palette.primary)
                                    Spacer()
                                    Text(verse.bookTitle)
                                        .font(VrajaTypography.labelSmall)
                                        .foregroundStyle(palette.onSurfaceVariant)
                                }
                                Text(verse.translation)
                                    .font(VrajaTypography.bodyMedium)
                                    .foregroundStyle(palette.onSurface)
                                    .lineLimit(3)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 16)
                }
            }
        }
    }

    private var searchResultsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SacredSectionHeader(title: "Search Results (\(viewModel.searchResults.count))")
                .padding(.horizontal, 16)

            if viewModel.searchResults.isEmpty {
                EmptySanctuaryView(
                    systemImage: "magnifyingglass",
                    title: "No Verses Matched",
                    subtitle: "Try another Sanskrit term or English keyword."
                )
            } else {
                ForEach(viewModel.searchResults) { verse in
                    Button {
                        container.router.push(.verseSwipeReader(scriptureId: verse.scriptureId, initialVerseId: verse.id))
                    } label: {
                        VrajaCard {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("\(verse.bookTitle) • \(verse.verseRef)")
                                    .font(VrajaTypography.labelMedium)
                                    .foregroundStyle(palette.primary)
                                Text(verse.translation)
                                    .font(VrajaTypography.bodyMedium)
                                    .foregroundStyle(palette.onSurface)
                                    .lineLimit(3)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 16)
                }
            }
        }
    }

    private func openBook(_ book: ScriptureBook) {
        if book.hasCantoDivision {
            container.router.push(.scriptureCanto(scriptureId: book.id))
        } else {
            container.router.push(.scriptureChapter(scriptureId: book.id, cantoNum: nil))
        }
    }
}

// MARK: - 2. Scripture Canto List

public struct ScriptureCantoView: View {
    @Environment(\.vrajaPalette) private var palette
    let container: AppContainer
    let scriptureId: String

    @State private var cantos: [Int] = []
    @State private var isLoading: Bool = true

    public init(container: AppContainer, scriptureId: String) {
        self.container = container
        self.scriptureId = scriptureId
    }

    public var body: some View {
        List {
            if isLoading {
                ProgressView()
            } else {
                ForEach(cantos, id: \.self) { canto in
                    Button {
                        container.router.push(.scriptureChapter(scriptureId: scriptureId, cantoNum: canto))
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Canto \(canto)")
                                    .font(VrajaTypography.titleMedium)
                                    .foregroundStyle(palette.onSurface)
                                Text("Skandha \(canto)")
                                    .font(VrajaTypography.bodySmall)
                                    .foregroundStyle(palette.onSurfaceVariant)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundStyle(palette.onSurfaceVariant)
                        }
                    }
                    .listRowBackground(palette.surfaceContainer)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(palette.background)
        .navigationTitle("Cantos")
        .task {
            cantos = await container.scriptureRepository.getCantos(scriptureId: scriptureId)
            isLoading = false
        }
    }
}

// MARK: - 3. Scripture Chapter List

public struct ScriptureChapterView: View {
    @Environment(\.vrajaPalette) private var palette
    let container: AppContainer
    let scriptureId: String
    let cantoNum: Int?

    @State private var chapters: [(chapterNum: Int, title: String, verseCount: Int, readCount: Int)] = []
    @State private var isLoading: Bool = true

    public init(container: AppContainer, scriptureId: String, cantoNum: Int?) {
        self.container = container
        self.scriptureId = scriptureId
        self.cantoNum = cantoNum
    }

    public var body: some View {
        List {
            if isLoading {
                ProgressView()
            } else {
                ForEach(chapters, id: \.chapterNum) { chapter in
                    Button {
                        container.router.push(.verseIndex(scriptureId: scriptureId, cantoNum: cantoNum, chapterNum: chapter.chapterNum))
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Chapter \(chapter.chapterNum): \(chapter.title)")
                                    .font(VrajaTypography.titleSmall)
                                    .foregroundStyle(palette.onSurface)
                                Text("\(chapter.readCount)/\(chapter.verseCount) verses read")
                                    .font(VrajaTypography.labelSmall)
                                    .foregroundStyle(palette.primary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundStyle(palette.onSurfaceVariant)
                        }
                    }
                    .listRowBackground(palette.surfaceContainer)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(palette.background)
        .navigationTitle(cantoNum.map { "Canto \($0) Chapters" } ?? "Chapters")
        .task {
            chapters = await container.scriptureRepository.getChapters(scriptureId: scriptureId, cantoNum: cantoNum)
            isLoading = false
        }
    }
}

// MARK: - 4. Verse Index Screen

public struct VerseIndexView: View {
    @Environment(\.vrajaPalette) private var palette
    let container: AppContainer
    let scriptureId: String
    let cantoNum: Int?
    let chapterNum: Int

    @State private var verses: [ScriptureVerseData] = []
    @State private var isLoading: Bool = true

    public init(container: AppContainer, scriptureId: String, cantoNum: Int?, chapterNum: Int) {
        self.container = container
        self.scriptureId = scriptureId
        self.cantoNum = cantoNum
        self.chapterNum = chapterNum
    }

    public var body: some View {
        List {
            if isLoading {
                ProgressView()
            } else {
                ForEach(verses) { verse in
                    Button {
                        container.router.push(.verseSwipeReader(scriptureId: scriptureId, initialVerseId: verse.id))
                    } label: {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: verse.isRead ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(verse.isRead ? palette.auspicious : palette.outline)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(verse.verseRef)
                                    .font(VrajaTypography.labelLarge)
                                    .foregroundStyle(palette.primary)
                                Text(verse.translation)
                                    .font(VrajaTypography.bodyMedium)
                                    .foregroundStyle(palette.onSurface)
                                    .lineLimit(2)
                            }
                            Spacer()
                            if verse.isBookmarked {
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
        .navigationTitle("Chapter \(chapterNum)")
        .task {
            verses = await container.scriptureRepository.getVerses(
                scriptureId: scriptureId,
                chapterNum: chapterNum,
                cantoNum: cantoNum
            )
            isLoading = false
        }
    }
}

// MARK: - 5. Verse Swipe Reader (with Timer, Font Scale, Word-for-Word, Purport, Story)

public struct VerseSwipeReaderView: View {
    @Environment(\.vrajaPalette) private var palette
    let container: AppContainer
    let scriptureId: String
    let initialVerseId: Int64

    @State private var verses: [ScriptureVerseData] = []
    @State private var currentVerseId: Int64 = 0
    @State private var sessionStartMillis: Int64 = Int64(Date().timeIntervalSince1970 * 1000)
    @State private var isLoading: Bool = true

    public init(container: AppContainer, scriptureId: String, initialVerseId: Int64) {
        self.container = container
        self.scriptureId = scriptureId
        self.initialVerseId = initialVerseId
    }

    public var body: some View {
        Group {
            if isLoading {
                LotusLoadingView()
            } else if verses.isEmpty {
                EmptySanctuaryView(
                    systemImage: "book",
                    title: "No Verses Loaded",
                    subtitle: "Try refreshing the Scripture library."
                )
            } else {
                TabView(selection: $currentVerseId) {
                    ForEach(verses) { verse in
                        VerseDetailPageView(
                            verse: verse,
                            fontScale: container.preferencesStore.readerFontScale,
                            onMarkRead: {
                                Task {
                                    await container.scriptureRepository.markVerseRead(id: verse.id, isRead: !verse.isRead)
                                    reloadVersesPreservingSelection()
                                }
                            },
                            onToggleBookmark: {
                                Task {
                                    _ = await container.scriptureRepository.toggleBookmark(id: verse.id)
                                    reloadVersesPreservingSelection()
                                }
                            }
                        )
                        .tag(verse.id)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
            }
        }
        .background(palette.background.ignoresSafeArea())
        .navigationTitle(currentVerse?.verseRef ?? "Reader")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button {
                    let current = container.preferencesStore.readerFontScale
                    container.preferencesStore.readerFontScale = current >= 1.35 ? 0.9 : (current + 0.15)
                } label: {
                    Image(systemName: "textformat.size")
                }
                if let currentVerse {
                    Button {
                        ShareCardRenderer.shareItems(["\(currentVerse.verseRef)\n\(currentVerse.sanskrit)\n\n\(currentVerse.translation)"])
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
                }
            }
        }
        .task {
            sessionStartMillis = Int64(Date().timeIntervalSince1970 * 1000)
            verses = await container.scriptureRepository.getVersesForScripture(scriptureId)
            currentVerseId = verses.contains(where: { $0.id == initialVerseId })
                ? initialVerseId
                : (verses.first?.id ?? 0)
            isLoading = false
        }
        .onDisappear {
            let nowMillis = Int64(Date().timeIntervalSince1970 * 1000)
            let elapsed = max(0, (nowMillis - sessionStartMillis) / 1000)
            let sid = scriptureId
            let start = sessionStartMillis
            if elapsed >= 5 {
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

    private var currentVerse: ScriptureVerseData? {
        verses.first { $0.id == currentVerseId }
    }

    private func reloadVersesPreservingSelection() {
        Task {
            verses = await container.scriptureRepository.getVersesForScripture(scriptureId)
        }
    }
}

private struct VerseDetailPageView: View {
    @Environment(\.vrajaPalette) private var palette
    let verse: ScriptureVerseData
    let fontScale: Double
    let onMarkRead: () -> Void
    let onToggleBookmark: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Text(verse.verseRef)
                        .font(VrajaTypography.labelLarge)
                        .foregroundStyle(palette.primary)
                    Spacer()
                    Button(action: onToggleBookmark) {
                        Image(systemName: verse.isBookmarked ? "bookmark.fill" : "bookmark")
                            .foregroundStyle(palette.primary)
                    }
                    Button(action: onMarkRead) {
                        Label(verse.isRead ? "Read" : "Mark Read", systemImage: verse.isRead ? "checkmark.circle.fill" : "checkmark.circle")
                            .font(VrajaTypography.labelMedium)
                            .foregroundStyle(verse.isRead ? palette.auspicious : palette.onSurfaceVariant)
                    }
                }

                VrajaCard {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(verse.sanskrit)
                            .font(VrajaTypography.sanskrit(size: 20 * fontScale))
                            .foregroundStyle(palette.onSurface)
                            .lineSpacing(6)
                        if !verse.transliteration.isEmpty {
                            Divider()
                            Text(verse.transliteration)
                                .font(VrajaTypography.transliteration(size: 15 * fontScale))
                                .foregroundStyle(palette.onSurfaceVariant)
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Translation")
                        .font(VrajaTypography.titleSmall)
                        .foregroundStyle(palette.primary)
                    Text(verse.translation)
                        .font(.system(size: 16 * fontScale))
                        .foregroundStyle(palette.onBackground)
                        .lineSpacing(4)
                }

                if !decodedWordMeanings.isEmpty {
                    VrajaCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Word-for-Word Synonyms")
                                .font(VrajaTypography.titleSmall)
                                .foregroundStyle(palette.primary)
                            ForEach(Array(decodedWordMeanings.enumerated()), id: \.offset) { _, pair in
                                HStack(alignment: .top, spacing: 6) {
                                    Text(pair.word)
                                        .fontWeight(.semibold)
                                        .foregroundStyle(palette.onSurface)
                                    Text("— \(pair.meaning)")
                                        .foregroundStyle(palette.onSurfaceVariant)
                                }
                                .font(.system(size: 14 * fontScale))
                            }
                        }
                    }
                }

                if let commentary = verse.commentary, !commentary.isEmpty {
                    VrajaCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(verse.commentarySource ?? "Purport")
                                .font(VrajaTypography.titleSmall)
                                .foregroundStyle(palette.primary)
                            Text(commentary)
                                .font(.system(size: 15 * fontScale))
                                .foregroundStyle(palette.onSurface)
                                .lineSpacing(4)
                        }
                    }
                }
            }
            .padding(20)
        }
    }

    private var decodedWordMeanings: [(word: String, meaning: String)] {
        guard let raw = verse.wordForWord, let data = raw.data(using: .utf8),
              let decoded = try? JSONDecoder().decode([WFWItem].self, from: data)
        else { return [] }
        return decoded.map { ($0.word, $0.meaning) }
    }
}

private struct WFWItem: Decodable {
    let word: String
    let meaning: String
}

// MARK: - 6. Scroll Chapter Reader & Legacy Gita Reader & Attribution

public struct VerseReaderView: View {
    let container: AppContainer
    let scriptureId: String
    let chapterNum: Int

    @State private var firstVerseId: Int64? = nil

    public init(container: AppContainer, scriptureId: String, chapterNum: Int) {
        self.container = container
        self.scriptureId = scriptureId
        self.chapterNum = chapterNum
    }

    public var body: some View {
        Group {
            if let firstVerseId {
                VerseSwipeReaderView(container: container, scriptureId: scriptureId, initialVerseId: firstVerseId)
            } else {
                LotusLoadingView()
            }
        }
        .task {
            let verses = await container.scriptureRepository.getVerses(scriptureId: scriptureId, chapterNum: chapterNum)
            firstVerseId = verses.first?.id ?? 0
        }
    }
}

public struct GitaReaderView: View {
    let container: AppContainer
    let chapter: Int
    let initialVerseIndex: Int

    @State private var targetVerseId: Int64? = nil

    public init(container: AppContainer, chapter: Int, initialVerseIndex: Int) {
        self.container = container
        self.chapter = chapter
        self.initialVerseIndex = initialVerseIndex
    }

    public var body: some View {
        Group {
            if let targetVerseId {
                VerseSwipeReaderView(container: container, scriptureId: "bhagavad_gita", initialVerseId: targetVerseId)
            } else {
                LotusLoadingView()
            }
        }
        .task {
            let verses = await container.scriptureRepository.getVerses(scriptureId: "bhagavad_gita", chapterNum: chapter)
            if initialVerseIndex >= 0 && initialVerseIndex < verses.count {
                targetVerseId = verses[initialVerseIndex].id
            } else {
                targetVerseId = verses.first?.id ?? 0
            }
        }
    }
}

public struct AttributionView: View {
    @Environment(\.vrajaPalette) private var palette

    public init() {}

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Scripture Sources & Public Domain Attributions")
                    .font(VrajaTypography.titleLarge)
                    .foregroundStyle(palette.onBackground)

                ForEach(ScriptureBook.allBooks) { book in
                    VrajaCard {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(book.title)
                                .font(VrajaTypography.titleSmall)
                                .foregroundStyle(palette.primary)
                            Text(book.primaryTranslation)
                                .font(VrajaTypography.labelMedium)
                                .foregroundStyle(palette.onSurface)
                            Text(book.licenseNote)
                                .font(VrajaTypography.bodySmall)
                                .foregroundStyle(palette.onSurfaceVariant)
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(palette.background.ignoresSafeArea())
        .navigationTitle("Attributions")
        .navigationBarTitleDisplayMode(.inline)
    }
}
