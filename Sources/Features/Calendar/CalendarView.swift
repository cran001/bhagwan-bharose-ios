import SwiftUI

public struct CalendarView: View {
    @Environment(\.vrajaPalette) private var palette
    @State private var viewModel: CalendarViewModel
    @State private var showCitySheet: Bool = false

    private let container: AppContainer
    private let weekdaySymbols = Calendar.current.veryShortWeekdaySymbols

    public init(container: AppContainer) {
        self.container = container
        self._viewModel = State(initialValue: CalendarViewModel(container: container))
    }

    public var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 16) {
                // Location & Sync Banner
                locationBanner

                // Month Header + Grid
                monthCalendarCard

                // Selected Day Observances & Parana Window
                selectedDayEventsSection

                // Daily Panchang Card
                if let panchang = viewModel.panchang {
                    panchangDetailCard(panchang)
                }

                // Choghadiya Muhurta Timeline
                if !viewModel.choghadiyas.isEmpty {
                    choghadiyaSection
                }
            }
            .padding(16)
        }
        .background(palette.background.ignoresSafeArea())
        .refreshable {
            await viewModel.refreshRemote()
        }
        .navigationTitle("Vraja Calendar")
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
                Button("Today") {
                    Task {
                        viewModel.displayedMonth = Date()
                        await viewModel.selectDate(Date())
                    }
                }
            }
        }
        .task {
            AnalyticsHelper.trackScreenView("calendar")
            await viewModel.load()
        }
        .sheet(isPresented: $showCitySheet) {
            cityPickerSheet
        }
    }

    private var locationBanner: some View {
        VrajaCard(padding: 12) {
            HStack {
                Image(systemName: "location.fill")
                    .foregroundStyle(palette.tertiary)
                VStack(alignment: .leading, spacing: 2) {
                    Text(viewModel.locationTitle)
                        .font(VrajaTypography.titleSmall)
                        .foregroundStyle(palette.onSurface)
                    Text(viewModel.calendarTimeZone.identifier)
                        .font(VrajaTypography.labelSmall)
                        .foregroundStyle(palette.onSurfaceVariant)
                }
                Spacer()
                Button("Change City") {
                    showCitySheet = true
                }
                .font(VrajaTypography.labelMedium)
                .buttonStyle(.bordered)
            }
        }
    }

    private var monthCalendarCard: some View {
        VrajaCard {
            VStack(spacing: 12) {
                HStack {
                    Button {
                        Task { await viewModel.changeMonth(by: -1) }
                    } label: {
                        Image(systemName: "chevron.left")
                            .padding(6)
                    }
                    Spacer()
                    Text(monthYearTitle(viewModel.displayedMonth))
                        .font(VrajaTypography.titleMedium)
                        .fontWeight(.semibold)
                        .foregroundStyle(palette.onSurface)
                    Spacer()
                    Button {
                        Task { await viewModel.changeMonth(by: 1) }
                    } label: {
                        Image(systemName: "chevron.right")
                            .padding(6)
                    }
                }

                // Weekday Header
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7)) {
                    ForEach(Array(weekdaySymbols.enumerated()), id: \.offset) { _, symbol in
                        Text(symbol)
                            .font(VrajaTypography.labelSmall)
                            .foregroundStyle(palette.onSurfaceVariant)
                            .frame(maxWidth: .infinity)
                    }
                }

                // Day Cells
                let days = daysInDisplayedMonth()
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 6) {
                    ForEach(Array(days.enumerated()), id: \.offset) { _, date in
                        if let date {
                            dayCell(date)
                        } else {
                            Color.clear.frame(height: 40)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func dayCell(_ date: Date) -> some View {
        let isSelected = Calendar.current.isDate(date, inSameDayAs: viewModel.selectedDate)
        let isToday = Calendar.current.isDateInToday(date)
        let events = viewModel.events(onDay: date)
        let hasEkadashi = events.contains { $0.eventType.localizedCaseInsensitiveContains("ekadash") }

        Button {
            Task { await viewModel.selectDate(date) }
        } label: {
            VStack(spacing: 2) {
                Text("\(Calendar.current.component(.day, from: date))")
                    .font(VrajaTypography.labelLarge)
                    .fontWeight(isSelected || isToday ? .bold : .regular)
                    .foregroundStyle(
                        isSelected
                        ? palette.onPrimary
                        : (isToday ? palette.primary : palette.onSurface)
                    )
                HStack(spacing: 3) {
                    if !events.isEmpty {
                        Circle()
                            .fill(hasEkadashi ? palette.primary : palette.tertiary)
                            .frame(width: 5, height: 5)
                    }
                }
                .frame(height: 6)
            }
            .frame(maxWidth: .infinity, minHeight: 40)
            .background(
                isSelected
                ? palette.primary
                : (isToday ? palette.primary.opacity(0.14) : Color.clear)
            )
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var selectedDayEventsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SacredSectionHeader(title: dayHeading(viewModel.selectedDate))

            if let parana = viewModel.paranaForSelectedDate,
               let paranaRange = DateTimeUtils.formatParanaPeriod(
                startMillis: parana.paranaStartTimeMillis,
                endMillis: parana.paranaEndTimeMillis,
                timeZone: viewModel.calendarTimeZone
               ) {
                VrajaCard(backgroundColor: palette.secondaryContainer.opacity(0.55)) {
                    HStack(spacing: 10) {
                        Image(systemName: "clock.badge.checkmark.fill")
                            .foregroundStyle(palette.auspicious)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Ekadashi Parana Window")
                                .font(VrajaTypography.titleSmall)
                                .foregroundStyle(palette.onSurface)
                            Text(paranaRange)
                                .font(VrajaTypography.bodySmall)
                                .foregroundStyle(palette.onSurfaceVariant)
                        }
                    }
                }
            }

            let dayEvents = viewModel.eventsForSelectedDate
            if dayEvents.isEmpty {
                VrajaCard {
                    Text("Regular Ekadashi-free day. Observe Brahma Muhurta and daily Japa sadhana.")
                        .font(VrajaTypography.bodyMedium)
                        .foregroundStyle(palette.onSurfaceVariant)
                }
            } else {
                ForEach(dayEvents) { event in
                    Button {
                        container.router.push(.eventDetail(kind: event.eventType, id: "\(event.id)"))
                    } label: {
                        VrajaCard {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(event.eventType.uppercased())
                                        .font(VrajaTypography.labelSmall)
                                        .fontWeight(.bold)
                                        .foregroundStyle(palette.primary)
                                    Text(event.eventName)
                                        .font(VrajaTypography.titleSmall)
                                        .foregroundStyle(palette.onSurface)
                                    if !event.description.isEmpty {
                                        Text(event.description)
                                            .font(VrajaTypography.bodySmall)
                                            .foregroundStyle(palette.onSurfaceVariant)
                                            .lineLimit(2)
                                    }
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundStyle(palette.onSurfaceVariant)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    @ViewBuilder
    private func panchangDetailCard(_ p: DrikPanchangaCalculator.DailyPanchangSnapshot) -> some View {
        VrajaCard {
            VStack(alignment: .leading, spacing: 10) {
                SacredSectionHeader(title: "Drik Panchanga", subtitle: "\(p.vedicVaar) • \(p.lunarMonthName)\(p.isAdhikMaas ? " (Adhik)" : "")")

                Divider()

                Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 8) {
                    GridRow {
                        panchangRow("Tithi", "\(p.tithi.pakshaName) \(p.tithi.name)")
                        panchangRow("Nakshatra", p.nakshatra.name)
                    }
                    GridRow {
                        panchangRow("Yoga", p.yoga.name)
                        panchangRow("Karana", p.karana.name)
                    }
                    GridRow {
                        panchangRow("Sunrise", DateTimeUtils.formatTimeForCalendarZone(p.sunriseMillis, timeZone: viewModel.calendarTimeZone))
                        panchangRow("Sunset", DateTimeUtils.formatTimeForCalendarZone(p.sunsetMillis, timeZone: viewModel.calendarTimeZone))
                    }
                    GridRow {
                        panchangRow(
                            "Abhijit",
                            DateTimeUtils.formatTimeRangeForCalendarZone(startMillis: p.abhijitStart, endMillis: p.abhijitEnd, timeZone: viewModel.calendarTimeZone) ?? "—"
                        )
                        panchangRow(
                            "Rahu Kaal",
                            DateTimeUtils.formatTimeRangeForCalendarZone(startMillis: p.rahuKaalStart, endMillis: p.rahuKaalEnd, timeZone: viewModel.calendarTimeZone) ?? "—"
                        )
                    }
                }

                if let bm = viewModel.brahmaMuhurta {
                    Text(String(format: "Brahma Muhurta: %02d:%02d – %02d:%02d", bm.startHour, bm.startMinute, bm.endHour, bm.endMinute))
                        .font(VrajaTypography.labelMedium)
                        .foregroundStyle(palette.auspicious)
                        .padding(.top, 4)
                }
            }
        }
    }

    @ViewBuilder
    private func panchangRow(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(VrajaTypography.labelSmall)
                .foregroundStyle(palette.onSurfaceVariant)
            Text(value)
                .font(VrajaTypography.bodyMedium)
                .fontWeight(.medium)
                .foregroundStyle(palette.onSurface)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var choghadiyaSection: some View {
        VrajaCard {
            VStack(alignment: .leading, spacing: 10) {
                SacredSectionHeader(title: "Choghadiya Muhurta", subtitle: "Day & night planetary periods")
                ForEach(Array(viewModel.choghadiyas.prefix(8).enumerated()), id: \.offset) { _, period in
                    HStack {
                        Circle()
                            .fill(colorForQuality(period.quality))
                            .frame(width: 8, height: 8)
                        Text("\(period.name) (\(period.isDay ? "Day" : "Night"))")
                            .font(VrajaTypography.bodyMedium)
                            .foregroundStyle(palette.onSurface)
                        Spacer()
                        Text(DateTimeUtils.formatTimeRangeForCalendarZone(
                            startMillis: period.startMillis,
                            endMillis: period.endMillis,
                            timeZone: viewModel.calendarTimeZone
                        ) ?? "")
                        .font(VrajaTypography.labelMedium)
                        .foregroundStyle(palette.onSurfaceVariant)
                    }
                }
            }
        }
    }

    private func colorForQuality(_ q: DrikPanchangaCalculator.ChoghadiyaQuality) -> Color {
        switch q {
        case .auspicious: return palette.auspicious
        case .neutral: return palette.primary
        case .inauspicious: return palette.inauspicious
        }
    }

    private var cityPickerSheet: some View {
        NavigationStack {
            Form {
                Section("Search City") {
                    TextField("e.g., Vrindavan, London, New York", text: $viewModel.citySearchQuery)
                    Button(viewModel.isSearchingCity ? "Updating..." : "Set City for Panchang") {
                        Task {
                            await viewModel.switchCity()
                            if viewModel.cityErrorMessage == nil {
                                showCitySheet = false
                            }
                        }
                    }
                    .disabled(viewModel.isSearchingCity)
                }
                if let err = viewModel.cityErrorMessage {
                    Section {
                        Text(err).foregroundStyle(palette.error)
                    }
                }
            }
            .navigationTitle("Calendar Location")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { showCitySheet = false }
                }
            }
        }
    }

    private func monthYearTitle(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "MMMM yyyy"
        return f.string(from: date)
    }

    private func dayHeading(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateStyle = .full
        return f.string(from: date)
    }

    private func daysInDisplayedMonth() -> [Date?] {
        let cal = Calendar(identifier: .gregorian)
        guard let monthInterval = cal.dateInterval(of: .month, for: viewModel.displayedMonth),
              let range = cal.range(of: .day, in: .month, for: viewModel.displayedMonth)
        else { return [] }

        let firstWeekday = cal.component(.weekday, from: monthInterval.start)
        let leadingEmpty = (firstWeekday - cal.firstWeekday + 7) % 7
        var result: [Date?] = Array(repeating: nil, count: leadingEmpty)

        for day in range {
            if let date = cal.date(byAdding: .day, value: day - 1, to: monthInterval.start) {
                result.append(date)
            }
        }
        return result
    }
}
