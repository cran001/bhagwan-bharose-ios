import SwiftUI

/// Horizontal circular "Sadhana Stories" quick-access row at the top of HomeScreen,
/// matching Android's SadhanaStoriesRow (Daily Japa, Today's Sadhana, Brahma Muhurta, Daily Darshan, 108 Names, Sticky Notes).
public struct SadhanaStoriesRow: View {
    @Environment(\.vrajaPalette) private var palette

    let todayRounds: Int
    let targetRounds: Int
    let completedTasksCount: Int
    let totalTasksCount: Int
    let brahmaMuhurta: BrahmaMuhurtaWindow?
    let onTapJapa: () -> Void
    let onTapTodo: () -> Void
    let onTapCalendar: () -> Void
    let onTapDarshan: () -> Void
    let onTapNames: () -> Void
    let onTapNotes: () -> Void

    public init(
        todayRounds: Int,
        targetRounds: Int,
        completedTasksCount: Int,
        totalTasksCount: Int,
        brahmaMuhurta: BrahmaMuhurtaWindow?,
        onTapJapa: @escaping () -> Void,
        onTapTodo: @escaping () -> Void,
        onTapCalendar: @escaping () -> Void,
        onTapDarshan: @escaping () -> Void,
        onTapNames: @escaping () -> Void,
        onTapNotes: @escaping () -> Void
    ) {
        self.todayRounds = todayRounds
        self.targetRounds = targetRounds
        self.completedTasksCount = completedTasksCount
        self.totalTasksCount = totalTasksCount
        self.brahmaMuhurta = brahmaMuhurta
        self.onTapJapa = onTapJapa
        self.onTapTodo = onTapTodo
        self.onTapCalendar = onTapCalendar
        self.onTapDarshan = onTapDarshan
        self.onTapNames = onTapNames
        self.onTapNotes = onTapNotes
    }

    public var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 16) {
                storyRing(
                    title: "Japa",
                    subtitle: "\(todayRounds)/\(targetRounds)",
                    systemImage: "circle.dotted.and.circle",
                    progress: targetRounds > 0 ? min(1, Double(todayRounds) / Double(targetRounds)) : 0,
                    accent: palette.primary,
                    action: onTapJapa
                )

                storyRing(
                    title: "Sadhana",
                    subtitle: "\(completedTasksCount)/\(max(1, totalTasksCount))",
                    systemImage: "checklist",
                    progress: totalTasksCount > 0 ? Double(completedTasksCount) / Double(totalTasksCount) : 0,
                    accent: palette.auspicious,
                    action: onTapTodo
                )

                storyRing(
                    title: "Muhurta",
                    subtitle: brahmaMuhurta.map { String(format: "%d:%02d", $0.startHour, $0.startMinute) } ?? "Sunrise",
                    systemImage: "sunrise.fill",
                    progress: 1.0,
                    accent: VrajaColors.accentSaffron,
                    action: onTapCalendar
                )

                storyRing(
                    title: "Darshan",
                    subtitle: "Gallery",
                    systemImage: "photo.artframe",
                    progress: 1.0,
                    accent: palette.tertiary,
                    action: onTapDarshan
                )

                storyRing(
                    title: "108 Names",
                    subtitle: "Krishna",
                    systemImage: "sparkles",
                    progress: 1.0,
                    accent: Color(hex: 0x9A3560),
                    action: onTapNames
                )

                storyRing(
                    title: "Notes",
                    subtitle: "Journal",
                    systemImage: "note.text",
                    progress: 1.0,
                    accent: palette.secondary,
                    action: onTapNotes
                )
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 6)
        }
    }

    @ViewBuilder
    private func storyRing(
        title: String,
        subtitle: String,
        systemImage: String,
        progress: Double,
        accent: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                ZStack {
                    Circle()
                        .stroke(accent.opacity(0.22), lineWidth: 3)
                        .frame(width: 62, height: 62)

                    Circle()
                        .trim(from: 0, to: max(0.05, progress))
                        .stroke(accent, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .frame(width: 62, height: 62)

                    Circle()
                        .fill(palette.surfaceContainer)
                        .frame(width: 54, height: 54)

                    Image(systemName: systemImage)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(accent)
                }
                Text(title)
                    .font(VrajaTypography.labelMedium)
                    .foregroundStyle(palette.onBackground)
                    .lineLimit(1)
                Text(subtitle)
                    .font(VrajaTypography.labelSmall)
                    .foregroundStyle(palette.onSurfaceVariant)
                    .lineLimit(1)
            }
            .frame(width: 68)
        }
        .buttonStyle(.plain)
    }
}
