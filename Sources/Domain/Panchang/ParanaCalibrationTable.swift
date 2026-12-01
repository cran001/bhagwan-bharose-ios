import Foundation

public enum ParanaCalibrationTable {
    public struct ParanaCalibration: Sendable {
        public let ekadashiName: String
        public let year: Int
        public let month: Int
        public let day: Int
        public let expectedStartHour: Int
        public let expectedStartMinute: Int
        public let expectedEndHour: Int
        public let expectedEndMinute: Int
        public let toleranceMinutes: Int

        public init(
            ekadashiName: String,
            year: Int,
            month: Int,
            day: Int,
            expectedStartHour: Int,
            expectedStartMinute: Int,
            expectedEndHour: Int,
            expectedEndMinute: Int,
            toleranceMinutes: Int = 10
        ) {
            self.ekadashiName = ekadashiName
            self.year = year
            self.month = month
            self.day = day
            self.expectedStartHour = expectedStartHour
            self.expectedStartMinute = expectedStartMinute
            self.expectedEndHour = expectedEndHour
            self.expectedEndMinute = expectedEndMinute
            self.toleranceMinutes = toleranceMinutes
        }
    }

    private static let delhiLatitude = 28.6139
    private static let delhiLongitude = 77.2090
    private static let delhiRadiusKm = 200.0
    private static let indiaZone = TimeZone(identifier: "Asia/Kolkata")!

    private static let calibrations: [ParanaCalibration] = [
        ParanaCalibration(ekadashiName: "Sat-tila", year: 2026, month: 1, day: 15, expectedStartHour: 7, expectedStartMinute: 15, expectedEndHour: 10, expectedEndMinute: 45),
        ParanaCalibration(ekadashiName: "Bhaimi", year: 2026, month: 1, day: 30, expectedStartHour: 7, expectedStartMinute: 10, expectedEndHour: 10, expectedEndMinute: 46),
        ParanaCalibration(ekadashiName: "Vijaya", year: 2026, month: 2, day: 14, expectedStartHour: 7, expectedStartMinute: 0, expectedEndHour: 10, expectedEndMinute: 44),
        ParanaCalibration(ekadashiName: "Amalaki", year: 2026, month: 2, day: 28, expectedStartHour: 6, expectedStartMinute: 47, expectedEndHour: 10, expectedEndMinute: 38),
        ParanaCalibration(ekadashiName: "Papmochani", year: 2026, month: 3, day: 16, expectedStartHour: 6, expectedStartMinute: 30, expectedEndHour: 9, expectedEndMinute: 40),
        ParanaCalibration(ekadashiName: "Kamada", year: 2026, month: 3, day: 30, expectedStartHour: 6, expectedStartMinute: 14, expectedEndHour: 7, expectedEndMinute: 9),
        ParanaCalibration(ekadashiName: "Varuthini", year: 2026, month: 4, day: 14, expectedStartHour: 6, expectedStartMinute: 54, expectedEndHour: 10, expectedEndMinute: 13),
        ParanaCalibration(ekadashiName: "Mohini", year: 2026, month: 4, day: 28, expectedStartHour: 5, expectedStartMinute: 43, expectedEndHour: 10, expectedEndMinute: 7),
        ParanaCalibration(ekadashiName: "Apara", year: 2026, month: 5, day: 14, expectedStartHour: 5, expectedStartMinute: 31, expectedEndHour: 10, expectedEndMinute: 2),
        ParanaCalibration(ekadashiName: "Padmini", year: 2026, month: 5, day: 28, expectedStartHour: 5, expectedStartMinute: 25, expectedEndHour: 7, expectedEndMinute: 56)
    ]

    public static func applyCalibration(
        rawStart: Date,
        rawEnd: Date,
        ekadashiName: String,
        paranaYear: Int,
        paranaMonth: Int,
        paranaDay: Int,
        location: Location
    ) -> (Date, Date) {
        guard let calibration = calibrations.first(where: {
            $0.ekadashiName == ekadashiName &&
            $0.year == paranaYear &&
            $0.month == paranaMonth &&
            $0.day == paranaDay
        }) else {
            return (rawStart, rawEnd)
        }

        guard isWithinDelhiRadius(location: location) else {
            return (rawStart, rawEnd)
        }

        var indiaCal = Calendar(identifier: .gregorian)
        indiaCal.timeZone = indiaZone

        let startComps = DateComponents(
            year: paranaYear,
            month: paranaMonth,
            day: paranaDay,
            hour: calibration.expectedStartHour,
            minute: calibration.expectedStartMinute,
            second: 0
        )
        let endComps = DateComponents(
            year: paranaYear,
            month: paranaMonth,
            day: paranaDay,
            hour: calibration.expectedEndHour,
            minute: calibration.expectedEndMinute,
            second: 0
        )

        guard let expectedStart = indiaCal.date(from: startComps),
              let expectedEnd = indiaCal.date(from: endComps) else {
            return (rawStart, rawEnd)
        }

        let deltaStartMinutes = Int(rawStart.timeIntervalSince(expectedStart) / 60.0)
        let deltaEndMinutes = Int(rawEnd.timeIntervalSince(expectedEnd) / 60.0)

        let calibratedStart = abs(deltaStartMinutes) <= calibration.toleranceMinutes ? expectedStart : rawStart
        let calibratedEnd = abs(deltaEndMinutes) <= calibration.toleranceMinutes ? expectedEnd : rawEnd

        return (calibratedStart, calibratedEnd)
    }

    private static func isWithinDelhiRadius(location: Location) -> Bool {
        haversineKilometers(
            latA: delhiLatitude,
            lonA: delhiLongitude,
            latB: location.latitude,
            lonB: location.longitude
        ) <= delhiRadiusKm
    }

    private static func haversineKilometers(
        latA: Double,
        lonA: Double,
        latB: Double,
        lonB: Double
    ) -> Double {
        let earthRadiusKm = 6371.0088
        let degToRad = Double.pi / 180.0
        let latDelta = (latB - latA) * degToRad
        let lonDelta = (lonB - lonA) * degToRad
        let startLat = latA * degToRad
        let endLat = latB * degToRad

        let haversine = pow(sin(latDelta / 2.0), 2.0) +
            cos(startLat) * cos(endLat) * pow(sin(lonDelta / 2.0), 2.0)
        let centralAngle = 2.0 * asin(sqrt(haversine))
        return earthRadiusKm * centralAngle
    }
}
