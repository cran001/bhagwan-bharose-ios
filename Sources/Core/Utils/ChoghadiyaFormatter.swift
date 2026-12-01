import Foundation

public enum ChoghadiyaFormatter {
    public static func name(_ period: DrikPanchangaCalculator.ChoghadiyaPeriod) -> String {
        period.name
    }

    public static func quality(_ period: DrikPanchangaCalculator.ChoghadiyaPeriod) -> String {
        switch period.quality {
        case .auspicious: return "Auspicious"
        case .neutral: return "Neutral"
        case .inauspicious: return "Inauspicious"
        }
    }

    public static func headline(_ period: DrikPanchangaCalculator.ChoghadiyaPeriod) -> String {
        "Choghadiya: \(name(period)) (\(quality(period)))"
    }

    public static func window(
        _ period: DrikPanchangaCalculator.ChoghadiyaPeriod,
        nowMillis: Int64,
        timeZone: TimeZone
    ) -> String {
        let start = DateTimeUtils.formatTimeForCalendarZone(period.startMillis, timeZone: timeZone)
        let end = DateTimeUtils.formatTimeForCalendarZone(period.endMillis, timeZone: timeZone)
        let rem = remaining(period, nowMillis: nowMillis)
        return "\(start) – \(end) · \(rem)"
    }

    public static func remaining(
        _ period: DrikPanchangaCalculator.ChoghadiyaPeriod,
        nowMillis: Int64
    ) -> String {
        let millis = period.remainingMillis(nowMillis: nowMillis)
        let totalMinutes = millis / 60_000
        if totalMinutes < 1 {
            return "ending now"
        } else if totalMinutes < 60 {
            return "\(totalMinutes) min left"
        } else {
            let h = totalMinutes / 60
            let m = totalMinutes % 60
            return "\(h)h \(m)m left"
        }
    }

    public static func qualityColorHex(_ period: DrikPanchangaCalculator.ChoghadiyaPeriod) -> UInt32 {
        switch period.quality {
        case .auspicious: return 0x8BC48A
        case .neutral: return 0xFFE0A3
        case .inauspicious: return 0xE9948A
        }
    }

    public static func currentPeriod(
        calculator: DrikPanchangaCalculator,
        nowMillis: Int64,
        year: Int,
        month: Int,
        day: Int,
        latitude: Double,
        longitude: Double
    ) -> DrikPanchangaCalculator.ChoghadiyaPeriod? {
        calculator.currentChoghadiya(
            nowMillis: nowMillis,
            year: year,
            month: month,
            day: day,
            latitude: latitude,
            longitude: longitude
        )
    }
}
