import SwiftUI

public struct EventDetailView: View {
    @Environment(\.vrajaPalette) private var palette
    let container: AppContainer
    let kind: String
    let eventIdOrDate: String

    @State private var event: VaishnavaEventData? = nil
    @State private var isLoading: Bool = true

    public init(container: AppContainer, kind: String, eventIdOrDate: String) {
        self.container = container
        self.kind = kind
        self.eventIdOrDate = eventIdOrDate
    }

    public var body: some View {
        ScrollView {
            if isLoading {
                LotusLoadingView()
            } else if let event {
                let tz = DateTimeUtils.resolveCalendarTimeZone(container.preferencesStore.calendarUserTimeZone)
                VStack(alignment: .leading, spacing: 18) {
                    VrajaCard(backgroundColor: palette.secondaryContainer.opacity(0.45)) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(event.eventType.uppercased())
                                .font(VrajaTypography.labelSmall)
                                .fontWeight(.bold)
                                .foregroundStyle(palette.primary)
                            Text(event.eventName)
                                .font(VrajaTypography.headlineSmall)
                                .foregroundStyle(palette.onSurface)
                            Text(DateTimeUtils.formatMillisToDateString(event.dateMillis, displayInUTC: true))
                                .font(VrajaTypography.bodyMedium)
                                .foregroundStyle(palette.onSurfaceVariant)
                        }
                    }

                    if let paranaText = DateTimeUtils.formatParanaPeriod(
                        startMillis: event.paranaStartTimeMillis,
                        endMillis: event.paranaEndTimeMillis,
                        timeZone: tz
                    ) {
                        VrajaCard {
                            VStack(alignment: .leading, spacing: 6) {
                                Label("Parana (Break Fast) Window", systemImage: "clock.badge.checkmark")
                                    .font(VrajaTypography.titleSmall)
                                    .foregroundStyle(palette.auspicious)
                                Text(paranaText)
                                    .font(VrajaTypography.bodyLarge)
                                    .foregroundStyle(palette.onSurface)
                            }
                        }
                    }

                    if !event.description.isEmpty {
                        VrajaCard {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Significance")
                                    .font(VrajaTypography.titleSmall)
                                    .foregroundStyle(palette.primary)
                                Text(event.description)
                                    .font(VrajaTypography.bodyLarge)
                                    .foregroundStyle(palette.onSurface)
                            }
                        }
                    }

                    if let guidelines = event.fastingGuidelines, !guidelines.isEmpty {
                        VrajaCard {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Fasting Guidelines")
                                    .font(VrajaTypography.titleSmall)
                                    .foregroundStyle(palette.primary)
                                Text(guidelines)
                                    .font(VrajaTypography.bodyMedium)
                                    .foregroundStyle(palette.onSurface)
                            }
                        }
                    }

                    if let url = event.detailsUrl, let parsed = URL(string: url) {
                        Link(destination: parsed) {
                            Label("Open Full Calendar Reference", systemImage: "safari")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                    }
                }
                .padding(16)
            } else {
                EmptySanctuaryView(
                    systemImage: "calendar.badge.exclamationmark",
                    title: "Observance Not Found",
                    subtitle: "Pull to refresh on the Calendar tab to reload the Vaishnava event list."
                )
            }
        }
        .background(palette.background.ignoresSafeArea())
        .navigationTitle(event?.eventName ?? "Observance Details")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let event {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        let summary = "\(event.eventName) — \(DateTimeUtils.formatMillisToDateString(event.dateMillis, displayInUTC: true))\n\n\(event.description)"
                        ShareCardRenderer.shareItems([summary])
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
                }
            }
        }
        .task {
            if let id = Int64(eventIdOrDate) {
                event = await container.calendarRepository.getEventById(id)
            } else if let dateMillis = DateTimeUtils.parseDateToUTCMillis(eventIdOrDate) {
                let all = await container.calendarRepository.getAllEvents()
                event = all.first { $0.dateMillis == dateMillis }
            }
            isLoading = false
        }
    }
}
