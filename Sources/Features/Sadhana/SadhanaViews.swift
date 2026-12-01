import Observation
import SwiftUI

// MARK: - 1. Sadhana To-Do Checklist

@MainActor
@Observable
public final class SadhanaToDoViewModel {
    public var tasks: [SadhanaTaskProgress] = []
    public var isLoading: Bool = true
    public var newTaskTitle: String = ""
    public var newTaskEmoji: String = "🪔"
    public var newTaskTarget: Int = 1

    private let container: AppContainer

    public init(container: AppContainer) {
        self.container = container
    }

    public func load() async {
        tasks = await container.sadhanaRepository.getDailyProgress()
        isLoading = false
    }

    public func toggle(_ progress: SadhanaTaskProgress) async {
        await container.sadhanaRepository.toggleTask(progress.task, currentlyCompleted: progress.isCompleted)
        await load()
    }

    public func increment(_ progress: SadhanaTaskProgress) async {
        await container.sadhanaRepository.incrementTask(progress.task)
        await load()
    }

    public func addCustomTask() async {
        guard !newTaskTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        _ = await container.sadhanaRepository.addCustomTask(
            title: newTaskTitle,
            iconEmoji: newTaskEmoji,
            targetValue: newTaskTarget
        )
        newTaskTitle = ""
        newTaskTarget = 1
        await load()
    }

    public func delete(_ task: SadhanaTaskData) async {
        guard !task.isDefault else { return }
        await container.sadhanaRepository.deleteTask(id: task.id)
        await load()
    }
}

public struct SadhanaToDoView: View {
    @Environment(\.vrajaPalette) private var palette
    @State private var viewModel: SadhanaToDoViewModel
    @State private var showAddSheet: Bool = false

    public init(container: AppContainer) {
        self._viewModel = State(initialValue: SadhanaToDoViewModel(container: container))
    }

    public var body: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                // Overall Progress Banner
                let completedCount = viewModel.tasks.filter(\.isCompleted).count
                let totalCount = max(1, viewModel.tasks.count)

                VrajaCard(backgroundColor: palette.secondaryContainer.opacity(0.5)) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Today's Sadhana Progress")
                                .font(VrajaTypography.titleSmall)
                                .foregroundStyle(palette.onSurface)
                            Spacer()
                            Text("\(completedCount)/\(viewModel.tasks.count)")
                                .font(VrajaTypography.labelLarge)
                                .fontWeight(.bold)
                                .foregroundStyle(palette.primary)
                        }
                        ProgressView(value: Double(completedCount) / Double(totalCount))
                            .tint(palette.primary)
                    }
                }

                if viewModel.isLoading {
                    LotusLoadingView()
                } else {
                    ForEach(viewModel.tasks) { progress in
                        VrajaCard {
                            HStack(spacing: 12) {
                                Text(progress.task.iconEmoji)
                                    .font(.title2)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(progress.task.title)
                                        .font(VrajaTypography.titleSmall)
                                        .foregroundStyle(palette.onSurface)
                                        .strikethrough(progress.isCompleted)
                                    Text("\(progress.completedValue)/\(progress.task.targetValue) \(progress.task.unit)")
                                        .font(VrajaTypography.labelSmall)
                                        .foregroundStyle(palette.onSurfaceVariant)
                                    ProgressView(value: progress.progressFraction)
                                        .tint(progress.isCompleted ? palette.auspicious : palette.primary)
                                }
                                Spacer()
                                if progress.task.completionType == SadhanaCompletionType.toggle {
                                    Button {
                                        Task { await viewModel.toggle(progress) }
                                    } label: {
                                        Image(systemName: progress.isCompleted ? "checkmark.circle.fill" : "circle")
                                            .font(.title2)
                                            .foregroundStyle(progress.isCompleted ? palette.auspicious : palette.outline)
                                    }
                                } else {
                                    Button("+1") {
                                        Task { await viewModel.increment(progress) }
                                    }
                                    .buttonStyle(.bordered)
                                }

                                if !progress.task.isDefault {
                                    Button(role: .destructive) {
                                        Task { await viewModel.delete(progress.task) }
                                    } label: {
                                        Image(systemName: "trash")
                                            .foregroundStyle(palette.error)
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(palette.background.ignoresSafeArea())
        .navigationTitle("Daily Sadhana Checklist")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showAddSheet = true
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $showAddSheet) {
            NavigationStack {
                Form {
                    TextField("Practice title (e.g., Tulasi Arati)", text: $viewModel.newTaskTitle)
                    Stepper("Daily target: \(viewModel.newTaskTarget)", value: $viewModel.newTaskTarget, in: 1...108)
                }
                .navigationTitle("Add Sadhana Practice")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Cancel") { showAddSheet = false }
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Add") {
                            Task {
                                await viewModel.addCustomTask()
                                showAddSheet = false
                            }
                        }
                    }
                }
            }
        }
        .task {
            AnalyticsHelper.trackScreenView("sadhana_todo")
            await viewModel.load()
        }
    }
}

// MARK: - 2. Guided Sadhana Paths

private struct SadhanaPathItem: Decodable, Identifiable {
    let id: String
    let name: String
    let description: String
    let chapters: Int
    let verses: Int
    let mode: String
}

public struct SadhanaPathsView: View {
    @Environment(\.vrajaPalette) private var palette
    let container: AppContainer
    @State private var paths: [SadhanaPathItem] = []

    public init(container: AppContainer) {
        self.container = container
    }

    public var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                ForEach(paths) { path in
                    let isActive = container.preferencesStore.currentPathId == path.id
                    VrajaCard(backgroundColor: isActive ? palette.secondaryContainer.opacity(0.45) : nil) {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text(path.name)
                                    .font(VrajaTypography.titleMedium)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(palette.onSurface)
                                Spacer()
                                Text(path.mode == "ongoing" ? "Active Path" : "Coming Soon")
                                    .font(VrajaTypography.labelSmall)
                                    .foregroundStyle(path.mode == "ongoing" ? palette.auspicious : palette.onSurfaceVariant)
                            }
                            Text(path.description)
                                .font(VrajaTypography.bodyMedium)
                                .foregroundStyle(palette.onSurfaceVariant)
                            if path.chapters > 0 {
                                Text("\(path.chapters) chapters • \(path.verses > 0 ? "\(path.verses) verses" : "Cantos 1–12")")
                                    .font(VrajaTypography.labelSmall)
                                    .foregroundStyle(palette.primary)
                            }
                            if path.mode == "ongoing" {
                                Button(isActive ? "Continue Path" : "Start Reading Path") {
                                    let formatter = DateFormatter()
                                    formatter.dateFormat = "yyyy-MM-dd"
                                    container.preferencesStore.updateSadhanaPath(
                                        pathId: path.id,
                                        day: max(1, container.preferencesStore.currentPathDay),
                                        startDate: formatter.string(from: Date())
                                    )
                                    container.router.push(.scriptureChapter(scriptureId: path.id, cantoNum: nil))
                                }
                                .buttonStyle(.borderedProminent)
                                .padding(.top, 4)
                            }
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(palette.background.ignoresSafeArea())
        .navigationTitle("Sadhana Paths")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            paths = (try? BundleAssetLoader.decodeJSON([SadhanaPathItem].self, named: "sadhana_paths.json")) ?? []
        }
    }
}

// MARK: - 3. 108 Names of Krishna

private struct KrishnaNameItem: Decodable, Identifiable {
    var id: Int { number }
    let number: Int
    let deity: String
    let sanskrit: String
    let transliteration: String
    let meaning: String
    let significance: String
    let story: String
    let scripture: String
    let category: String
}

public struct NamesOfTheLordView: View {
    @Environment(\.vrajaPalette) private var palette
    @State private var names: [KrishnaNameItem] = []
    @State private var selectedCategory: String = "All"
    @State private var searchText: String = ""
    @State private var expandedId: Int? = nil

    private let categories = ["All", "Quality", "Pastime", "Form", "Relationship", "Abode"]

    public init() {}

    public var body: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(categories, id: \.self) { cat in
                            Button {
                                selectedCategory = cat
                            } label: {
                                Text(cat)
                                    .font(VrajaTypography.labelMedium)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(selectedCategory == cat ? palette.primaryContainer : palette.surfaceContainer)
                                    .foregroundStyle(selectedCategory == cat ? palette.onPrimaryContainer : palette.onSurface)
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 16)
                }

                ForEach(filteredNames) { item in
                    VrajaCard {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(alignment: .top) {
                                Text("#\(item.number)")
                                    .font(VrajaTypography.labelMedium)
                                    .foregroundStyle(palette.primary)
                                    .frame(width: 34, alignment: .leading)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.sanskrit)
                                        .font(VrajaTypography.sanskrit(size: 19))
                                        .foregroundStyle(palette.onSurface)
                                    Text(item.transliteration)
                                        .font(VrajaTypography.titleSmall)
                                        .foregroundStyle(palette.primary)
                                }
                                Spacer()
                                Text(item.category)
                                    .font(VrajaTypography.labelSmall)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(categoryColor(item.category).opacity(0.16))
                                    .foregroundStyle(categoryColor(item.category))
                                    .clipShape(Capsule())
                            }

                            Text(item.meaning)
                                .font(VrajaTypography.bodyMedium)
                                .foregroundStyle(palette.onSurface)

                            if expandedId == item.id {
                                Divider()
                                Text(item.significance)
                                    .font(VrajaTypography.bodySmall)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(palette.primary)
                                Text(item.story)
                                    .font(VrajaTypography.bodySmall)
                                    .foregroundStyle(palette.onSurfaceVariant)
                                Text("Reference: \(item.scripture)")
                                    .font(VrajaTypography.labelSmall)
                                    .foregroundStyle(palette.onSurfaceVariant)
                            }

                            Button(expandedId == item.id ? "Hide Story" : "Read Significance") {
                                withAnimation {
                                    expandedId = (expandedId == item.id) ? nil : item.id
                                }
                            }
                            .font(VrajaTypography.labelMedium)
                            .foregroundStyle(palette.primary)
                        }
                    }
                    .padding(.horizontal, 16)
                }
            }
            .padding(.vertical, 12)
        }
        .background(palette.background.ignoresSafeArea())
        .searchable(text: $searchText, prompt: "Search name or meaning...")
        .navigationTitle("108 Names of Krishna")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            names = (try? BundleAssetLoader.decodeJSON([KrishnaNameItem].self, named: "krishna_names.json")) ?? []
        }
    }

    private var filteredNames: [KrishnaNameItem] {
        names.filter { item in
            let catOk = selectedCategory == "All" || item.category.localizedCaseInsensitiveContains(selectedCategory)
            let searchOk = searchText.isEmpty
                || item.transliteration.localizedCaseInsensitiveContains(searchText)
                || item.meaning.localizedCaseInsensitiveContains(searchText)
                || item.sanskrit.localizedCaseInsensitiveContains(searchText)
            return catOk && searchOk
        }
    }

    private func categoryColor(_ cat: String) -> Color {
        switch cat.lowercased() {
        case "quality": return palette.isDark ? VrajaColors.categoryQualityDark : VrajaColors.categoryQualityLight
        case "pastime": return palette.isDark ? VrajaColors.categoryPastimeDark : VrajaColors.categoryPastimeLight
        case "form": return palette.isDark ? VrajaColors.categoryFormDark : VrajaColors.categoryFormLight
        case "relationship": return palette.isDark ? VrajaColors.categoryRelationshipDark : VrajaColors.categoryRelationshipLight
        default: return palette.isDark ? VrajaColors.categoryAbodeDark : VrajaColors.categoryAbodeLight
        }
    }
}
