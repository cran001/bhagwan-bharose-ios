import Foundation

public enum DateTimeUtils {
    public static func formatMillisToHMS(_ millis: Int64) -> String {
        guard millis >= 0 else { return "00:00" }
        let totalSeconds = millis / 1000
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        let seconds = totalSeconds % 60
        if hours > 0 {
            return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%02d:%02d", minutes, seconds)
        }
    }

    public static func formatMillisToDateString(
        _ millis: Int64?,
        dateFormat: String = "MMMM d, yyyy",
        displayInUTC: Bool = false
    ) -> String {
        guard let millis else { return "N/A" }
        let formatter = DateFormatter()
        formatter.dateFormat = dateFormat
        formatter.locale = Locale.current
        formatter.timeZone = displayInUTC ? TimeZone(identifier: "UTC") : TimeZone.current
        return formatter.string(from: Date(timeIntervalSince1970: Double(millis) / 1000.0))
    }

    public static func formatMillisToTimeString(
        _ millis: Int64?,
        dateFormat: String = "HH:mm"
    ) -> String {
        guard let millis else { return "N/A" }
        let formatter = DateFormatter()
        formatter.dateFormat = dateFormat
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        return formatter.string(from: Date(timeIntervalSince1970: Double(millis) / 1000.0))
    }

    public static func resolveCalendarTimeZone(_ rawTimeZone: String?) -> TimeZone {
        guard let raw = rawTimeZone?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else {
            return TimeZone.current
        }
        if let tz = TimeZone(identifier: raw) {
            return tz
        }
        let normalized = normalizeOffset(raw)
        if let seconds = parseOffsetSeconds(normalized),
           let tz = TimeZone(secondsFromGMT: seconds) {
            return tz
        }
        return TimeZone.current
    }

    public static func formatTimeForCalendarZone(
        _ millis: Int64?,
        timeZone: TimeZone,
        format: String = "h:mm a"
    ) -> String {
        guard let millis else { return "N/A" }
        let formatter = DateFormatter()
        formatter.dateFormat = format
        formatter.locale = Locale.current
        formatter.timeZone = timeZone
        return formatter.string(from: Date(timeIntervalSince1970: Double(millis) / 1000.0))
    }

    public static func formatDateForCalendarZone(
        _ millis: Int64?,
        timeZone: TimeZone,
        format: String = "MMMM d, yyyy"
    ) -> String {
        guard let millis else { return "N/A" }
        let formatter = DateFormatter()
        formatter.dateFormat = format
        formatter.locale = Locale.current
        formatter.timeZone = timeZone
        return formatter.string(from: Date(timeIntervalSince1970: Double(millis) / 1000.0))
    }

    public static func formatTimeRangeForCalendarZone(
        startMillis: Int64?,
        endMillis: Int64?,
        timeZone: TimeZone,
        format: String = "h:mm a"
    ) -> String? {
        guard let startMillis, let endMillis else { return nil }
        let start = formatTimeForCalendarZone(startMillis, timeZone: timeZone, format: format)
        let end = formatTimeForCalendarZone(endMillis, timeZone: timeZone, format: format)
        guard start != "N/A", end != "N/A" else { return nil }
        return "\(start) - \(end)"
    }

    public static func formatParanaPeriod(
        startMillis: Int64?,
        endMillis: Int64?,
        timeZone: TimeZone
    ) -> String? {
        guard let startMillis, let endMillis else { return nil }
        guard let range = formatTimeRangeForCalendarZone(
            startMillis: startMillis,
            endMillis: endMillis,
            timeZone: timeZone
        ) else {
            return "Parana time: Information unavailable"
        }
        let displayDate = formatDateForCalendarZone(startMillis, timeZone: timeZone)
        let zoneLabel = timeZone.abbreviation() ?? timeZone.identifier
        return "\(range) (\(zoneLabel)) on \(displayDate)"
    }

    public static func parseDateToUTCMillis(_ dateString: String?) -> Int64? {
        guard let dateString, !dateString.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return nil
        }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        guard let date = formatter.date(from: dateString.trimmingCharacters(in: .whitespacesAndNewlines)) else {
            return nil
        }
        return Int64(date.timeIntervalSince1970 * 1000.0)
    }

    public static func parseDateTimeToUTCMillis(_ dateString: String?, _ timeString: String?) -> Int64? {
        guard let dateString, !dateString.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              let timeString, !timeString.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return nil
        }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        guard let date = formatter.date(from: "\(dateString) \(timeString)") else {
            return nil
        }
        return Int64(date.timeIntervalSince1970 * 1000.0)
    }

    public static func epochDay(for date: Date, in timeZone: TimeZone = .current) -> Int64 {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone
        let start = cal.startOfDay(for: date)
        let secondsOffset = Int64(timeZone.secondsFromGMT(for: start))
        let localSeconds = Int64(start.timeIntervalSince1970) + secondsOffset
        return localSeconds / 86400
    }

    public static func utcDateKeyMillis(year: Int, month: Int, day: Int) -> Int64 {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        let comps = DateComponents(year: year, month: month, day: day, hour: 0, minute: 0, second: 0)
        let date = cal.date(from: comps) ?? Date()
        return Int64(date.timeIntervalSince1970 * 1000.0)
    }

    public static func utcDateKeyMillis(for date: Date, in sourceZone: TimeZone = .current) -> Int64 {
        var sourceCal = Calendar(identifier: .gregorian)
        sourceCal.timeZone = sourceZone
        let ymd = sourceCal.dateComponents([.year, .month, .day], from: date)
        return utcDateKeyMillis(year: ymd.year ?? 2026, month: ymd.month ?? 1, day: ymd.day ?? 1)
    }

    public static func todayStartMillis(in timeZone: TimeZone = .current) -> Int64 {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone
        let start = cal.startOfDay(for: Date())
        return Int64(start.timeIntervalSince1970 * 1000.0)
    }

    private static func normalizeOffset(_ rawOffset: String) -> String {
        let sign = rawOffset.hasPrefix("-") ? "-" : "+"
        let body = rawOffset.replacingOccurrences(of: "+", with: "").replacingOccurrences(of: "-", with: "")
        let parts = body.split(separator: ":")
        let hours = String(format: "%02d", Int(parts.first ?? "0") ?? 0)
        let minutes = String(format: "%02d", Int(parts.dropFirst().first ?? "0") ?? 0)
        return "\(sign)\(hours):\(minutes)"
    }

    private static func parseOffsetSeconds(_ normalized: String) -> Int? {
        let sign = normalized.hasPrefix("-") ? -1 : 1
        let body = normalized.dropFirst()
        let parts = body.split(separator: ":")
        guard parts.count == 2,
              let h = Int(parts[0]),
              let m = Int(parts[1]) else { return nil }
        return sign * (h * 3600 + m * 60)
    }
}
