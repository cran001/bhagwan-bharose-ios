import Foundation
import Kingfisher
import Photos
import UIKit

/// Manages Kingfisher memory/disk caching (250 MB cap), saving Darshan images to Photos,
/// and staging wallpapers into the shared App Group container for WidgetKit.
public actor ImageCacheManager {

    private static let diskCacheLimitBytes: UInt = 250 * 1024 * 1024 // 250 MB matching Android parity
    private static let widgetWallpaperFilename = "widget_darshan_wallpaper.jpg"

    public init() {}

    /// Configures global Kingfisher cache limits at app startup.
    @MainActor
    public func configure() {
        let cache = ImageCache.default
        cache.diskStorage.config.sizeLimit = Self.diskCacheLimitBytes
        cache.diskStorage.config.expiration = .days(30)
        cache.memoryStorage.config.totalCostLimit = 64 * 1024 * 1024
        ImageDownloader.default.downloadTimeout = 20
    }

    public func clearAllCaches() async {
        await MainActor.run {
            ImageCache.default.clearMemoryCache()
        }
        await withCheckedContinuation { continuation in
            ImageCache.default.clearDiskCache {
                continuation.resume()
            }
        }
        if let sharedURL = sharedWallpaperFileURL() {
            try? FileManager.default.removeItem(at: sharedURL)
        }
    }

    /// Downloads (or loads from Kingfisher cache) the image at `urlString` and saves it into Apple Photos.
    public func saveImageToPhotos(from urlString: String) async throws {
        guard let url = URL(string: urlString) else {
            throw ImageSaveError.invalidURL
        }

        let image = try await fetchUIImage(url: url)

        let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard status == .authorized || status == .limited else {
            throw ImageSaveError.photoPermissionDenied
        }

        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            PHPhotoLibrary.shared().performChanges({
                PHAssetChangeRequest.creationRequestForAsset(from: image)
            }, completionHandler: { success, error in
                if let error {
                    continuation.resume(throwing: error)
                } else if success {
                    continuation.resume()
                } else {
                    continuation.resume(throwing: ImageSaveError.saveFailed)
                }
            })
        }
    }

    /// Stages a downloaded Darshan image inside the App Group container so Lock Screen & Quote widgets can display it offline.
    @discardableResult
    public func stageWallpaperForWidget(from urlString: String, title: String, preferencesStore: UserPreferencesStore) async -> String? {
        guard let url = URL(string: urlString),
              let image = try? await fetchUIImage(url: url),
              let targetURL = sharedWallpaperFileURL()
        else {
            return nil
        }

        // Downscale if huge so WidgetKit stays well below extension memory limits
        let resized = downscaleForWidget(image: image, maxDimension: 1200)
        guard let jpegData = resized.jpegData(compressionQuality: 0.85) else {
            return nil
        }

        do {
            try jpegData.write(to: targetURL, options: [.atomic])
            await MainActor.run {
                preferencesStore.saveWidgetDarshanWallpaper(
                    url: urlString,
                    title: title,
                    localFilename: Self.widgetWallpaperFilename
                )
            }
            return Self.widgetWallpaperFilename
        } catch {
            return nil
        }
    }

    private func fetchUIImage(url: URL) async throws -> UIImage {
        try await withCheckedThrowingContinuation { continuation in
            KingfisherManager.shared.retrieveImage(with: url) { result in
                switch result {
                case .success(let value):
                    continuation.resume(returning: value.image)
                case .failure(let error):
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    private func sharedWallpaperFileURL() -> URL? {
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: UserPreferencesKeys.appGroupIdentifier)?
            .appendingPathComponent(Self.widgetWallpaperFilename)
    }

    private func downscaleForWidget(image: UIImage, maxDimension: CGFloat) -> UIImage {
        let size = image.size
        let longest = max(size.width, size.height)
        guard longest > maxDimension, longest > 0 else { return image }
        let ratio = maxDimension / longest
        let newSize = CGSize(width: size.width * ratio, height: size.height * ratio)
        let renderer = UIGraphicsImageRenderer(size: newSize)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }
}

public enum ImageSaveError: Error, LocalizedError, Sendable {
    case invalidURL
    case photoPermissionDenied
    case saveFailed

    public var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid wallpaper URL."
        case .photoPermissionDenied:
            return "Photos access is required to save Darshan wallpapers. Please allow access in Settings."
        case .saveFailed:
            return "Could not save the image to your Photos library."
        }
    }
}
