import SwiftUI

/// Top-level coordinator switching cleanly between Onboarding, Auth, and the Main 4-Tab Sanctuary
/// (`Home`, `Calendar`, `Scriptures`, `Profile`), mirroring Android `AppNavigation.kt`.
public struct RootView: View {
    @Environment(\.vrajaPalette) private var palette
    @Bindable var container: AppContainer

    public init(container: AppContainer) {
        self.container = container
    }

    public var body: some View {
        Group {
            switch container.startDestination {
            case .onboarding:
                OnboardingView(container: container)
            case .auth:
                AuthView(container: container)
            case .main:
                MainTabScaffold(container: container)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: container.startDestination)
    }
}

private struct MainTabScaffold: View {
    @Environment(\.vrajaPalette) private var palette
    @Bindable var container: AppContainer

    var body: some View {
        @Bindable var router = container.router

        TabView(selection: $router.selectedTab) {
            NavigationStack(path: $router.homePath) {
                HomeView(container: container)
                    .navigationDestination(for: AppRoute.self) { route in
                        AppRouteDestinationView(route: route, container: container)
                    }
            }
            .tabItem {
                Label("Home", systemImage: "house.fill")
            }
            .tag(MainTab.home)

            NavigationStack(path: $router.calendarPath) {
                CalendarView(container: container)
                    .navigationDestination(for: AppRoute.self) { route in
                        AppRouteDestinationView(route: route, container: container)
                    }
            }
            .tabItem {
                Label("Calendar", systemImage: "calendar")
            }
            .tag(MainTab.calendar)

            NavigationStack(path: $router.scripturesPath) {
                ScriptureLibraryView(container: container)
                    .navigationDestination(for: AppRoute.self) { route in
                        AppRouteDestinationView(route: route, container: container)
                    }
            }
            .tabItem {
                Label("Scriptures", systemImage: "book.closed.fill")
            }
            .tag(MainTab.scriptures)

            NavigationStack(path: $router.profilePath) {
                ProfileView(container: container)
                    .navigationDestination(for: AppRoute.self) { route in
                        AppRouteDestinationView(route: route, container: container)
                    }
            }
            .tabItem {
                Label("Profile", systemImage: "person.circle.fill")
            }
            .tag(MainTab.profile)
        }
        .tint(palette.primary)
        .sheet(isPresented: $router.isDrawerPresented) {
            AppDrawerView(container: container)
                .vrajaTheme(container.preferencesStore.appTheme)
        }
        .fullScreenCover(item: $router.fullScreenShantiMode) { mode in
            ShantiNowView(container: container, initialMode: mode)
                .vrajaTheme(container.preferencesStore.appTheme)
        }
    }
}

extension MeditateMode: Identifiable {
    public var id: String { rawValue }
}

/// Exhaustive destination router mapping every `AppRoute` to its corresponding SwiftUI screen.
public struct AppRouteDestinationView: View {
    let route: AppRoute
    let container: AppContainer

    public init(route: AppRoute, container: AppContainer) {
        self.route = route
        self.container = container
    }

    @ViewBuilder
    public var body: some View {
        switch route {
        case .languageSelection:
            LanguageSelectionView(container: container)
        case .profileSetup:
            ProfileSetupView(container: container)
        case .eventDetail(let kind, let id):
            EventDetailView(container: container, kind: kind, eventIdOrDate: id)
        case .scriptureCanto(let scriptureId):
            ScriptureCantoView(container: container, scriptureId: scriptureId)
        case .scriptureChapter(let scriptureId, let cantoNum):
            ScriptureChapterView(container: container, scriptureId: scriptureId, cantoNum: cantoNum)
        case .verseIndex(let scriptureId, let cantoNum, let chapterNum):
            VerseIndexView(container: container, scriptureId: scriptureId, cantoNum: cantoNum, chapterNum: chapterNum)
        case .verseReader(let scriptureId, let chapterNum):
            VerseReaderView(container: container, scriptureId: scriptureId, chapterNum: chapterNum)
        case .verseSwipeReader(let scriptureId, let initialVerseId):
            VerseSwipeReaderView(container: container, scriptureId: scriptureId, initialVerseId: initialVerseId)
        case .gitaReader(let chapter, let initialVerseIndex):
            GitaReaderView(container: container, chapter: chapter, initialVerseIndex: initialVerseIndex)
        case .attribution:
            AttributionView()
        case .puranaLibrary:
            PuranaLibraryView(container: container)
        case .puranaStoryList(let puranaId):
            PuranaStoryListView(container: container, puranaId: puranaId)
        case .puranaStoryReader(let storyId):
            PuranaStoryReaderView(container: container, storyId: storyId)
        case .krishnaNames108:
            NamesOfTheLordView()
        case .sadhanaPaths:
            SadhanaPathsView(container: container)
        case .sadhanaTodo:
            SadhanaToDoView(container: container)
        case .japaCounter:
            ShantiNowView(container: container, initialMode: .japa, isPushed: true)
        case .shantiNow:
            ShantiNowView(container: container, initialMode: .guided, isPushed: true)
        case .stickyNotes:
            StickyNotesView(container: container)
        case .noteEditor(let noteId):
            NoteEditorView(container: container, noteId: noteId)
        case .vrajaGallery(let selectionMode):
            GalleryView(container: container, selectionMode: selectionMode)
        case .wallpaperDetail(let wallpaperId):
            WallpaperDetailView(container: container, wallpaperId: wallpaperId)
        case .statsDetail(let statsType):
            StatsDetailView(container: container, initialTab: statsType)
        case .settings:
            SettingsView(container: container)
        case .reminders:
            RemindersView(container: container)
        case .changePhone:
            ChangePhoneView(container: container)
        case .legal(let title, let url):
            LegalWebView(title: title, urlString: url)
        case .openSourceLicenses:
            OpenSourceLicensesView()
        }
    }
}
