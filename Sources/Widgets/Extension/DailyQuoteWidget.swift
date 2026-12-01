import SwiftUI
import UIKit
import WidgetKit

public struct QuoteWidgetEntry: TimelineEntry {
    public let date: Date
    public let snapshot: WidgetSharedStore.WidgetSnapshotData
}

public struct QuoteTimelineProvider: TimelineProvider {
    public init() {}

    public func placeholder(in context: Context) -> QuoteWidgetEntry {
        QuoteWidgetEntry(date: Date(), snapshot: WidgetSharedStore.loadSnapshot())
    }

    public func getSnapshot(in context: Context, completion: @escaping (QuoteWidgetEntry) -> Void) {
        completion(QuoteWidgetEntry(date: Date(), snapshot: WidgetSharedStore.loadSnapshot()))
    }

    public func getTimeline(in context: Context, completion: @escaping (Timeline<QuoteWidgetEntry>) -> Void) {
        let now = Date()
        let entry = QuoteWidgetEntry(date: now, snapshot: WidgetSharedStore.loadSnapshot(for: now))
        let nextUpdate = Calendar.current.date(byAdding: .hour, value: 4, to: now) ?? now.addingTimeInterval(14400)
        completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
    }
}

public struct DailyQuoteWidget: Widget {
    public static let kind = "DailyQuoteWidget"

    public init() {}

    public var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: QuoteTimelineProvider()) { entry in
            QuoteWidgetEntryView(entry: entry)
                .containerBackground(for: .widget) {
                    if let data = entry.snapshot.darshanImageData, let uiImage = UIImage(data: data) {
                        ZStack {
                            Image(uiImage: uiImage)
                                .resizable()
                                .scaledToFill()
                            LinearGradient(
                                colors: [Color.black.opacity(0.4), Color.black.opacity(0.8)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        }
                    } else {
                        LinearGradient(
                            colors: [VrajaColors.verseGradientTop, VrajaColors.verseGradientMid, VrajaColors.verseGradientBottom],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    }
                }
        }
        .configurationDisplayName("Daily Darshan & Quote")
        .description("Sacred Gita reflections paired with your chosen Deity Darshan.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular])
    }
}

private struct QuoteWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: QuoteWidgetEntry

    var body: some View {
        let s = entry.snapshot
        if family == .accessoryRectangular {
            VStack(alignment: .leading, spacing: 2) {
                Text("\"\(s.quoteText)\"")
                    .font(.system(size: 11, weight: .medium))
                    .lineLimit(2)
                Text("— \(s.quoteSource)")
                    .font(.system(size: 10))
                    .opacity(0.8)
                    .lineLimit(1)
            }
            .widgetURL(URL(string: "bhagwanbharose://japa"))
        } else {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(s.darshanWallpaperTitle?.uppercased() ?? "DAILY WISDOM")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Color(hex: 0xFFE082))
                        .lineLimit(1)
                    Spacer()
                }
                Spacer(minLength: 2)
                Text("\"\(s.quoteText)\"")
                    .font(.system(size: family == .systemSmall ? 12 : 14, weight: .medium, design: .serif))
                    .foregroundStyle(.white)
                    .lineLimit(family == .systemSmall ? 4 : 3)
                Text("— \(s.quoteSource)")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color(hex: 0xFFE082))
                    .lineLimit(1)
            }
            .padding(12)
            .widgetURL(URL(string: "bhagwanbharose://japa"))
        }
    }
}
