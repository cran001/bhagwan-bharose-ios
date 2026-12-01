import SwiftUI
import UIKit
import WidgetKit

public struct PanchangWidgetEntry: TimelineEntry {
    public let date: Date
    public let snapshot: WidgetSharedStore.WidgetSnapshotData
}

public struct PanchangTimelineProvider: TimelineProvider {
    public init() {}

    public func placeholder(in context: Context) -> PanchangWidgetEntry {
        PanchangWidgetEntry(date: Date(), snapshot: WidgetSharedStore.loadSnapshot())
    }

    public func getSnapshot(in context: Context, completion: @escaping (PanchangWidgetEntry) -> Void) {
        completion(PanchangWidgetEntry(date: Date(), snapshot: WidgetSharedStore.loadSnapshot()))
    }

    public func getTimeline(in context: Context, completion: @escaping (Timeline<PanchangWidgetEntry>) -> Void) {
        let now = Date()
        let entry = PanchangWidgetEntry(date: now, snapshot: WidgetSharedStore.loadSnapshot(for: now))
        // Refresh every ~45 minutes so Choghadiya and Tithi stay fresh
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 45, to: now) ?? now.addingTimeInterval(2700)
        completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
    }
}

public struct PanchangLockScreenWidget: Widget {
    public static let kind = "PanchangLockScreenWidget"

    public init() {}

    public var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: PanchangTimelineProvider()) { entry in
            PanchangWidgetEntryView(entry: entry)
                .containerBackground(for: .widget) {
                    widgetBackground(for: entry.snapshot)
                }
        }
        .configurationDisplayName("Vaishnava Panchang")
        .description("Live Tithi, Nakshatra, Choghadiya Muhurta & Darshan on your Lock or Home Screen.")
        .supportedFamilies([
            .accessoryRectangular,
            .accessoryInline,
            .accessoryCircular,
            .systemSmall,
            .systemMedium,
            .systemLarge
        ])
    }

    @ViewBuilder
    private func widgetBackground(for snapshot: WidgetSharedStore.WidgetSnapshotData) -> some View {
        if let data = snapshot.darshanImageData, let uiImage = UIImage(data: data) {
            ZStack {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
                LinearGradient(
                    colors: [Color.black.opacity(0.45), Color.black.opacity(0.75)],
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

private struct PanchangWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: PanchangWidgetEntry

    var body: some View {
        let s = entry.snapshot
        let p = s.panchang

        switch family {
        case .accessoryInline:
            Text("\(p.tithi.pakshaName) \(p.tithi.name) • \(p.nakshatra.name)")
                .widgetURL(URL(string: "bhagwanbharose://calendar"))

        case .accessoryCircular:
            VStack(spacing: 1) {
                Image(systemName: "sun.max.fill")
                    .font(.caption)
                Text(p.tithi.name.prefix(5))
                    .font(.system(size: 10, weight: .bold))
                    .lineLimit(1)
            }
            .widgetAccentable()
            .widgetURL(URL(string: "bhagwanbharose://calendar"))

        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 2) {
                Text("\(p.tithi.pakshaName) \(p.tithi.name)")
                    .font(.system(size: 13, weight: .bold))
                    .lineLimit(1)
                if let chog = s.currentChoghadiya {
                    Text("\(chog.name) • \(p.nakshatra.name)")
                        .font(.system(size: 11))
                        .lineLimit(1)
                } else {
                    Text(p.nakshatra.name)
                        .font(.system(size: 11))
                        .lineLimit(1)
                }
                if let upcoming = s.upcomingEkadashiTitle {
                    Text(upcoming)
                        .font(.system(size: 10))
                        .opacity(0.85)
                        .lineLimit(1)
                }
            }
            .widgetURL(URL(string: "bhagwanbharose://calendar"))

        case .systemSmall:
            homeWidgetContent(heightDp: 150, widthDp: 150, snapshot: s)
                .widgetURL(URL(string: "bhagwanbharose://calendar"))

        case .systemMedium:
            homeWidgetContent(heightDp: 155, widthDp: 320, snapshot: s)
                .widgetURL(URL(string: "bhagwanbharose://calendar"))

        default: // .systemLarge
            homeWidgetContent(heightDp: 340, widthDp: 320, snapshot: s)
                .widgetURL(URL(string: "bhagwanbharose://calendar"))
        }
    }

    @ViewBuilder
    private func homeWidgetContent(heightDp: Float, widthDp: Float, snapshot s: WidgetSharedStore.WidgetSnapshotData) -> some View {
        let p = s.panchang
        let plan = CalendarWidgetLayoutPolicy.plan(heightDp: heightDp, widthDp: widthDp)

        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("\(p.lunarMonthName) • \(s.locationTitle)")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color(hex: 0xFFE082))
                    .lineLimit(1)
                Spacer()
                Text(p.vedicVaar)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.white.opacity(0.8))
            }

            Text("\(p.tithi.pakshaName) \(p.tithi.name)")
                .font(.system(size: CGFloat(plan.titleSp + 2), weight: .bold))
                .foregroundStyle(.white)
                .lineLimit(1)

            if let chog = s.currentChoghadiya {
                HStack(spacing: 4) {
                    Circle()
                        .fill(chogColor(chog.quality))
                        .frame(width: 6, height: 6)
                    Text("\(chog.name) Muhurta")
                        .font(.system(size: CGFloat(plan.bodySp), weight: .semibold))
                        .foregroundStyle(.white.opacity(0.95))
                    if plan.choghadiyaWindow,
                       let range = DateTimeUtils.formatTimeRangeForCalendarZone(
                        startMillis: chog.startMillis,
                        endMillis: chog.endMillis,
                        timeZone: s.timeZone
                       ) {
                        Text("(\(range))")
                            .font(.system(size: 10))
                            .foregroundStyle(.white.opacity(0.8))
                            .lineLimit(1)
                    }
                }
            }

            if plan.eventHeadline, let upcoming = s.upcomingEkadashiTitle {
                Text("Next: \(upcoming)")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Color(hex: 0xFFCC80))
                    .lineLimit(1)
            }

            if plan.nakshatra {
                Text("Nakshatra: \(p.nakshatra.name)")
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.9))
                    .lineLimit(1)
            }

            if plan.yogaKarana {
                Text("Yoga: \(p.yoga.name) • Karana: \(p.karana.name)")
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.85))
                    .lineLimit(1)
            }

            if plan.sunTimes {
                let rise = DateTimeUtils.formatTimeForCalendarZone(p.sunriseMillis, timeZone: s.timeZone)
                let set = DateTimeUtils.formatTimeForCalendarZone(p.sunsetMillis, timeZone: s.timeZone)
                Text("Sunrise \(rise) • Sunset \(set)")
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.85))
                    .lineLimit(1)
            }

            if plan.kala {
                let rahu = DateTimeUtils.formatTimeRangeForCalendarZone(
                    startMillis: p.rahuKaalStart,
                    endMillis: p.rahuKaalEnd,
                    timeZone: s.timeZone
                ) ?? "—"
                Text("Rahu Kaal: \(rahu)")
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.8))
                    .lineLimit(1)
            }

            Spacer(minLength: 0)
        }
        .padding(CGFloat(plan.paddingDp))
    }

    private func chogColor(_ q: DrikPanchangaCalculator.ChoghadiyaQuality) -> Color {
        switch q {
        case .auspicious: return VrajaColors.auspiciousDark
        case .neutral: return VrajaColors.accentSaffron
        case .inauspicious: return VrajaColors.inauspiciousDark
        }
    }
}
