import Foundation
import UserNotifications

public enum NotificationChannels {
    public static let ekadashi = "ekadashi_reminders"
    public static let festival = "festival_alerts"
    public static let parana = "parana_times"
    public static let mangalArati = "mangal_arati"
    public static let general = "general_alerts"
}

@MainActor
public final class NotificationManager {
    public static let shared = NotificationManager()

    private init() {}

    public func requestAuthorization() async -> Bool {
        let center = UNUserNotificationCenter.current()
        do {
            return try await center.requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }

    public func authorizationStatus() async -> UNAuthorizationStatus {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        return settings.authorizationStatus
    }

    public func rescheduleReminders(
        preferences: UserPreferencesStore,
        upcomingEvents: [VaishnavaEventData]
    ) async {
        let center = UNUserNotificationCenter.current()
        let status = await authorizationStatus()
        guard status == .authorized || status == .provisional else { return }

        // Clear previously scheduled local reminders before rebuilding
        let pending = await center.pendingNotificationRequests()
        let reminderIds = pending
            .map(\.identifier)
            .filter {
                $0.hasPrefix("ekadashi_") ||
                $0.hasPrefix("parana_") ||
                $0.hasPrefix("festival_") ||
                $0 == "mangal_arati_daily"
            }
        center.removePendingNotificationRequests(withIdentifiers: reminderIds)

        if preferences.mangalAratiRemindersEnabled {
            await scheduleDailyMangalArati(timeString: preferences.mangalAratiTime, center: center)
        }

        let now = Date()
        let maxEvents = upcomingEvents.prefix(20)
        for event in maxEvents {
            let eventDate = Date(timeIntervalSince1970: Double(event.dateMillis) / 1000.0)
            let isEkadashi = event.eventType.localizedCaseInsensitiveContains("ekadash")
                || event.eventName.localizedCaseInsensitiveContains("ekadashi")
                || event.eventName.localizedCaseInsensitiveContains("ekādaśī")

            if isEkadashi, preferences.ekadashiRemindersEnabled {
                await scheduleEventReminder(
                    id: "ekadashi_\(event.id)_\(event.dateMillis)",
                    title: "Ekadashi Today: \(event.eventName)",
                    body: event.fastingGuidelines ?? "Auspicious fasting day dedicated to Lord Vishnu.",
                    fireDate: morningFireDate(on: eventDate, hour: 6, minute: 0),
                    route: "calendar",
                    now: now,
                    center: center
                )
            } else if event.isMajorEvent, preferences.festivalRemindersEnabled {
                await scheduleEventReminder(
                    id: "festival_\(event.id)_\(event.dateMillis)",
                    title: event.eventName,
                    body: event.description,
                    fireDate: morningFireDate(on: eventDate, hour: 7, minute: 0),
                    route: "calendar",
                    now: now,
                    center: center
                )
            }

            if preferences.paranaRemindersEnabled,
               let paranaStartMillis = event.paranaStartTimeMillis {
                let paranaDate = Date(timeIntervalSince1970: Double(paranaStartMillis) / 1000.0)
                let fireDate = paranaDate.addingTimeInterval(-15 * 60)
                await scheduleEventReminder(
                    id: "parana_\(event.id)_\(paranaStartMillis)",
                    title: "Parana Reminder — \(event.eventName)",
                    body: "Break fast window opens in 15 minutes.",
                    fireDate: fireDate,
                    route: "calendar",
                    now: now,
                    center: center
                )
            }
        }
    }

    private func scheduleDailyMangalArati(timeString: String, center: UNUserNotificationCenter) async {
        let parts = timeString.split(separator: ":").compactMap { Int($0) }
        let hour = parts.first ?? 4
        let minute = parts.dropFirst().first ?? 30

        var components = DateComponents()
        components.hour = hour
        components.minute = minute

        let content = UNMutableNotificationContent()
        content.title = "Mangal Arati Time"
        content.body = "Begin your morning darshan, kirtan, and japa during Brahma Muhurta."
        content.sound = .default
        content.userInfo = ["navigation_destination": "japa"]

        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        let request = UNNotificationRequest(identifier: "mangal_arati_daily", content: content, trigger: trigger)
        try? await center.add(request)
    }

    private func scheduleEventReminder(
        id: String,
        title: String,
        body: String,
        fireDate: Date,
        route: String,
        now: Date,
        center: UNUserNotificationCenter
    ) async {
        guard fireDate > now else { return }
        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = String(body.prefix(160))
        content.sound = .default
        content.userInfo = ["navigation_destination": route]

        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        try? await center.add(request)
    }

    private func morningFireDate(on utcDayDate: Date, hour: Int, minute: Int) -> Date {
        var utcCal = Calendar(identifier: .gregorian)
        utcCal.timeZone = TimeZone(identifier: "UTC")!
        let ymd = utcCal.dateComponents([.year, .month, .day], from: utcDayDate)
        var localCal = Calendar.current
        localCal.timeZone = .current
        var target = DateComponents()
        target.year = ymd.year
        target.month = ymd.month
        target.day = ymd.day
        target.hour = hour
        target.minute = minute
        return localCal.date(from: target) ?? utcDayDate
    }
}
