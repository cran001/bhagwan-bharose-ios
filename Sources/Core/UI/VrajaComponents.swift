import Kingfisher
import SwiftUI
import UIKit

/// Shared sacred manuscript card container used across Home, Calendar, Scriptures, Puranas, and Profile.
public struct VrajaCard<Content: View>: View {
    @Environment(\.vrajaPalette) private var palette
    private let backgroundColor: Color?
    private let cornerRadius: CGFloat
    private let padding: CGFloat
    private let content: () -> Content

    public init(
        backgroundColor: Color? = nil,
        cornerRadius: CGFloat = VrajaShapes.medium,
        padding: CGFloat = 16,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.backgroundColor = backgroundColor
        self.cornerRadius = cornerRadius
        self.padding = padding
        self.content = content
    }

    public var body: some View {
        content()
            .padding(padding)
            .background(backgroundColor ?? palette.surfaceContainer)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(palette.outlineVariant.opacity(0.65), lineWidth: 1)
            )
    }
}

/// Consistent section header with optional trailing action.
public struct SacredSectionHeader: View {
    @Environment(\.vrajaPalette) private var palette
    let title: String
    var subtitle: String? = nil
    var actionTitle: String? = nil
    var onAction: (() -> Void)? = nil

    public init(title: String, subtitle: String? = nil, actionTitle: String? = nil, onAction: (() -> Void)? = nil) {
        self.title = title
        self.subtitle = subtitle
        self.actionTitle = actionTitle
        self.onAction = onAction
    }

    public var body: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(VrajaTypography.titleMedium)
                    .fontWeight(.semibold)
                    .foregroundStyle(palette.onBackground)
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(VrajaTypography.bodySmall)
                        .foregroundStyle(palette.onSurfaceVariant)
                }
            }
            Spacer()
            if let actionTitle, let onAction {
                Button(actionTitle, action: onAction)
                    .font(VrajaTypography.labelMedium)
                    .foregroundStyle(palette.primary)
            }
        }
    }
}

/// Sacred loading placeholder using breathing lotus/peacock accent.
public struct LotusLoadingView: View {
    @Environment(\.vrajaPalette) private var palette
    let message: String

    public init(message: String = "Loading sacred sanctuary...") {
        self.message = message
    }

    public var body: some View {
        VStack(spacing: 12) {
            ProgressView()
                .tint(palette.primary)
                .scaleEffect(1.1)
            Text(message)
                .font(VrajaTypography.bodyMedium)
                .foregroundStyle(palette.onSurfaceVariant)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(24)
    }
}

/// Consistent empty state card/view.
public struct EmptySanctuaryView: View {
    @Environment(\.vrajaPalette) private var palette
    let systemImage: String
    let title: String
    let subtitle: String
    var actionTitle: String? = nil
    var onAction: (() -> Void)? = nil

    public init(
        systemImage: String,
        title: String,
        subtitle: String,
        actionTitle: String? = nil,
        onAction: (() -> Void)? = nil
    ) {
        self.systemImage = systemImage
        self.title = title
        self.subtitle = subtitle
        self.actionTitle = actionTitle
        self.onAction = onAction
    }

    public var body: some View {
        VStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.system(size: 36))
                .foregroundStyle(palette.primary.opacity(0.85))
            Text(title)
                .font(VrajaTypography.titleMedium)
                .fontWeight(.semibold)
                .foregroundStyle(palette.onBackground)
                .multilineTextAlignment(.center)
            Text(subtitle)
                .font(VrajaTypography.bodyMedium)
                .foregroundStyle(palette.onSurfaceVariant)
                .multilineTextAlignment(.center)
            if let actionTitle, let onAction {
                Button(actionTitle, action: onAction)
                    .buttonStyle(.borderedProminent)
                    .padding(.top, 4)
            }
        }
        .padding(32)
        .frame(maxWidth: .infinity)
    }
}

/// Async remote image view powered by Kingfisher with manuscript placeholder shimmer.
public struct KingfisherImageView: View {
    @Environment(\.vrajaPalette) private var palette
    let urlString: String?
    var contentMode: SwiftUI.ContentMode = .fill

    public init(urlString: String?, contentMode: SwiftUI.ContentMode = .fill) {
        self.urlString = urlString
        self.contentMode = contentMode
    }

    public var body: some View {
        if let urlString, !urlString.isEmpty, let url = URL(string: urlString) {
            KFImage(url)
                .placeholder {
                    ZStack {
                        palette.surfaceContainerHigh
                        Image(systemName: "photo.artframe")
                            .font(.title2)
                            .foregroundStyle(palette.onSurfaceVariant.opacity(0.5))
                    }
                }
                .retry(maxCount: 2, interval: .seconds(1))
                .fade(duration: 0.22)
                .resizable()
                .aspectRatio(contentMode: contentMode)
        } else {
            ZStack {
                palette.surfaceContainerHigh
                Image(systemName: "sparkles")
                    .font(.title2)
                    .foregroundStyle(palette.primary.opacity(0.6))
            }
        }
    }
}

/// Renders branded shareable cards (Daily Verse, Katha Story, Event) into a `UIImage` for UIActivityViewController.
@MainActor
public enum ShareCardRenderer {

    public static func renderVerseCard(verse: DailyVerse) -> UIImage? {
        let card = VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("BHAGWAN BHAROSE • VERSE OF THE DAY")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(Color(hex: 0xFFE082))
                Spacer()
                Text(verse.reference)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.9))
            }
            if !verse.sanskrit.isEmpty {
                Text(verse.sanskrit)
                    .font(.system(size: 17, design: .serif))
                    .foregroundStyle(.white)
                    .lineSpacing(4)
            }
            Text("\"\(verse.translation)\"")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(.white.opacity(0.95))
                .lineSpacing(3)
            Text("— \(verse.scriptureTitle)")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color(hex: 0xFFE082))
        }
        .padding(24)
        .frame(width: 360)
        .background(
            LinearGradient(
                colors: [VrajaColors.verseGradientTop, VrajaColors.verseGradientMid, VrajaColors.verseGradientBottom],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

        let renderer = ImageRenderer(content: card)
        renderer.scale = 3.0
        return renderer.uiImage
    }

    public static func shareItems(_ items: [Any]) {
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let rootVC = windowScene.windows.first(where: \.isKeyWindow)?.rootViewController ?? windowScene.windows.first?.rootViewController
        else { return }

        let controller = UIActivityViewController(activityItems: items, applicationActivities: nil)
        var topVC = rootVC
        while let presented = topVC.presentedViewController {
            topVC = presented
        }
        if let popover = controller.popoverPresentationController {
            popover.sourceView = topVC.view
            popover.sourceRect = CGRect(x: topVC.view.bounds.midX, y: topVC.view.bounds.midY, width: 1, height: 1)
        }
        topVC.present(controller, animated: true)
    }
}
