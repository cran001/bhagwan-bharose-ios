import SwiftUI
import WidgetKit

// MARK: - 1. Vraja Gallery Grid

public struct GalleryView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.vrajaPalette) private var palette
    @State private var viewModel: GalleryViewModel

    private let container: AppContainer
    private let selectionMode: String?
    private let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    public init(container: AppContainer, selectionMode: String? = nil) {
        self.container = container
        self.selectionMode = selectionMode
        self._viewModel = State(initialValue: GalleryViewModel(container: container))
    }

    public var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 14) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        categoryChip(id: "ALL", title: "All")
                        Button {
                            viewModel.favoritesOnly.toggle()
                        } label: {
                            Label("Favorites", systemImage: viewModel.favoritesOnly ? "heart.fill" : "heart")
                                .font(VrajaTypography.labelMedium)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(viewModel.favoritesOnly ? palette.primaryContainer : palette.surfaceContainer)
                                .foregroundStyle(viewModel.favoritesOnly ? palette.onPrimaryContainer : palette.onSurface)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)

                        ForEach(viewModel.categories) { cat in
                            categoryChip(id: cat.id, title: cat.name)
                        }
                    }
                    .padding(.horizontal, 16)
                }

                if viewModel.isLoading {
                    LotusLoadingView(message: "Loading Vraja Gallery...")
                } else if viewModel.visibleImages.isEmpty {
                    EmptySanctuaryView(
                        systemImage: "photo.on.rectangle.angled",
                        title: "No Darshan Images",
                        subtitle: "Try clearing filters or pulling to refresh from Vraja Content Hub."
                    )
                } else {
                    LazyVGrid(columns: columns, spacing: 10) {
                        ForEach(viewModel.visibleImages) { item in
                            Button {
                                if let selectionMode {
                                    applySelection(item, mode: selectionMode)
                                } else {
                                    container.router.push(.wallpaperDetail(wallpaperId: item.id))
                                }
                            } label: {
                                ZStack(alignment: .bottomLeading) {
                                    KingfisherImageView(urlString: item.thumbnailUrl ?? item.optimalImageUrl(maxWidthPixels: 720))
                                        .frame(height: 220)
                                        .clipped()

                                    LinearGradient(
                                        colors: [.clear, .black.opacity(0.65)],
                                        startPoint: .center,
                                        endPoint: .bottom
                                    )

                                    HStack {
                                        Text(item.title)
                                            .font(VrajaTypography.labelSmall)
                                            .fontWeight(.semibold)
                                            .foregroundStyle(.white)
                                            .lineLimit(1)
                                        Spacer()
                                        if item.isFavorite {
                                            Image(systemName: "heart.fill")
                                                .font(.caption)
                                                .foregroundStyle(.red)
                                        }
                                    }
                                    .padding(8)
                                }
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 16)
                }
            }
            .padding(.vertical, 12)
        }
        .background(palette.background.ignoresSafeArea())
        .refreshable {
            await viewModel.load(syncRemote: true)
        }
        .navigationTitle(selectionMode == nil ? "Vraja Gallery" : "Choose Darshan")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            AnalyticsHelper.trackScreenView("vraja_gallery")
            await viewModel.load(syncRemote: true)
        }
    }

    @ViewBuilder
    private func categoryChip(id: String, title: String) -> some View {
        let isSelected = viewModel.selectedCategoryId == id
        Button {
            viewModel.selectedCategoryId = id
        } label: {
            Text(title)
                .font(VrajaTypography.labelMedium)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(isSelected ? palette.primaryContainer : palette.surfaceContainer)
                .foregroundStyle(isSelected ? palette.onPrimaryContainer : palette.onSurface)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private func applySelection(_ item: ImageResourceData, mode: String) {
        let fullUrl = item.optimalImageUrl(maxWidthPixels: 1170)
        Task {
            if mode == "LOCK_SCREEN" {
                container.preferencesStore.lockScreenImageUrl = fullUrl
                _ = await container.imageCacheManager.stageWallpaperForWidget(
                    from: fullUrl,
                    title: item.title,
                    preferencesStore: container.preferencesStore
                )
                WidgetCenter.shared.reloadAllTimelines()
            } else {
                container.preferencesStore.homeScreenWallpaperUrl = fullUrl
            }
            dismiss()
        }
    }
}

// MARK: - 2. Wallpaper Detail Screen ("Save to Photos" + WidgetKit Lock Screen Widget)

public struct WallpaperDetailView: View {
    @Environment(\.vrajaPalette) private var palette
    let container: AppContainer
    let wallpaperId: String

    @State private var image: ImageResourceData? = nil
    @State private var isLoading: Bool = true
    @State private var isWorking: Bool = false
    @State private var feedbackMessage: String? = nil

    public init(container: AppContainer, wallpaperId: String) {
        self.container = container
        self.wallpaperId = wallpaperId
    }

    public var body: some View {
        ScrollView {
            if isLoading {
                LotusLoadingView()
            } else if let image {
                let fullUrl = image.optimalImageUrl(maxWidthPixels: 1170)
                VStack(alignment: .leading, spacing: 18) {
                    KingfisherImageView(urlString: fullUrl, contentMode: .fit)
                        .frame(maxWidth: .infinity)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                    VStack(alignment: .leading, spacing: 6) {
                        Text(image.title)
                            .font(VrajaTypography.headlineSmall)
                            .foregroundStyle(palette.onBackground)
                        Text(image.category)
                            .font(VrajaTypography.labelMedium)
                            .foregroundStyle(palette.primary)
                        if let source = image.sourceName, !source.isEmpty {
                            Text("Temple / Source: \(source)")
                                .font(VrajaTypography.bodySmall)
                                .foregroundStyle(palette.onSurfaceVariant)
                        }
                        if let desc = image.description, !desc.isEmpty {
                            Text(desc)
                                .font(VrajaTypography.bodyMedium)
                                .foregroundStyle(palette.onSurface)
                                .padding(.top, 4)
                        }
                    }

                    if let feedbackMessage {
                        Text(feedbackMessage)
                            .font(VrajaTypography.labelMedium)
                            .foregroundStyle(palette.auspicious)
                    }

                    // Primary iOS Native Actions replacing Android WallpaperManager
                    VStack(spacing: 10) {
                        Button {
                            Task {
                                isWorking = true
                                do {
                                    try await container.imageCacheManager.saveImageToPhotos(from: fullUrl)
                                    feedbackMessage = "Saved to Photos! You can also assign it as your iPhone Wallpaper from Photos."
                                } catch {
                                    feedbackMessage = error.localizedDescription
                                }
                                isWorking = false
                            }
                        } label: {
                            Label("Save to Photos", systemImage: "square.and.arrow.down.fill")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(isWorking)

                        Button {
                            Task {
                                isWorking = true
                                container.preferencesStore.lockScreenImageUrl = fullUrl
                                _ = await container.imageCacheManager.stageWallpaperForWidget(
                                    from: fullUrl,
                                    title: image.title,
                                    preferencesStore: container.preferencesStore
                                )
                                WidgetCenter.shared.reloadAllTimelines()
                                feedbackMessage = "Updated your Darshan Lock Screen & Quote Widget!"
                                isWorking = false
                            }
                        } label: {
                            Label("Use in Lock Screen & Quote Widget", systemImage: "rectangle.on.rectangle")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .disabled(isWorking)
                    }
                }
                .padding(16)
            } else {
                EmptySanctuaryView(
                    systemImage: "photo",
                    title: "Darshan Not Found",
                    subtitle: "Please return to Vraja Gallery."
                )
            }
        }
        .background(palette.background.ignoresSafeArea())
        .navigationTitle(image?.title ?? "Darshan")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let image {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        Task {
                            let next = await container.imageRepository.toggleFavorite(id: image.id, currentIsFavorite: image.isFavorite)
                            self.image?.isFavorite = next
                        }
                    } label: {
                        Image(systemName: image.isFavorite ? "heart.fill" : "heart")
                    }
                    Button {
                        ShareCardRenderer.shareItems([image.title, URL(string: image.optimalImageUrl(maxWidthPixels: 1170)) as Any].compactMap { $0 })
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
                }
            }
        }
        .task {
            image = await container.imageRepository.getImageById(wallpaperId)
            if let image {
                await container.imageRepository.markViewed(id: image.id)
            }
            isLoading = false
        }
    }
}
