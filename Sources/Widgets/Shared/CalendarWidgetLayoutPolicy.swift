import Foundation

public enum CalendarWidgetLayoutPolicy {
    public static let mandatoryRows = 4
    private static let shortHeightDp: Float = 100
    private static let lineHeightFactor: Float = 1.4
    private static let paddingTightDp: Float = 6
    private static let paddingNormalDp: Float = 12
    private static let bodySp: Float = 12
    private static let titleSp: Float = 14
    private static let windowMinWidthDp: Float = 200

    public struct Plan: Sendable, Equatable {
        public let paddingDp: Float
        public let bodySp: Float
        public let titleSp: Float
        public let totalRowBudget: Int
        public let optionalRows: Int
        public let mandatoryRowsFit: Bool
        public let choghadiyaWindow: Bool
        public let eventHeadline: Bool
        public let tithiEnd: Bool
        public let nakshatra: Bool
        public let yogaKarana: Bool
        public let sunTimes: Bool
        public let kala: Bool
    }

    public static func plan(heightDp: Float, widthDp: Float, fontScale: Float = 1.0) -> Plan {
        let short = heightDp < shortHeightDp
        let paddingDp = short ? paddingTightDp : paddingNormalDp
        let titleSpValue = short ? bodySp : titleSp

        let scale = max(0.85, fontScale)
        let bodyRowDp = bodySp * scale * lineHeightFactor
        let titleRowDp = titleSpValue * scale * lineHeightFactor
        let hostAllowanceDp: Float = short ? 0 : 14
        let usableDp = heightDp - (2 * paddingDp)

        let mandatoryDp = (2 * titleRowDp) + (2 * bodyRowDp)
        let mandatoryRowsFit = usableDp >= mandatoryDp

        let leftoverDp = max(0, usableDp - mandatoryDp - hostAllowanceDp)
        let optionalRows = max(0, Int(floor(leftoverDp / bodyRowDp)))

        var remaining = optionalRows
        func take(_ condition: Bool = true) -> Bool {
            guard condition, remaining > 0 else { return false }
            remaining -= 1
            return true
        }

        let choghadiyaWindow = take(widthDp >= windowMinWidthDp)
        let eventHeadline = take()
        let tithiEnd = take()
        let nakshatra = take()
        let yogaKarana = take()
        let sunTimes = take()
        let kala = take()

        return Plan(
            paddingDp: paddingDp,
            bodySp: bodySp,
            titleSp: titleSpValue,
            totalRowBudget: mandatoryRows + optionalRows,
            optionalRows: optionalRows,
            mandatoryRowsFit: mandatoryRowsFit,
            choghadiyaWindow: choghadiyaWindow,
            eventHeadline: eventHeadline,
            tithiEnd: tithiEnd,
            nakshatra: nakshatra,
            yogaKarana: yogaKarana,
            sunTimes: sunTimes,
            kala: kala
        )
    }
}
