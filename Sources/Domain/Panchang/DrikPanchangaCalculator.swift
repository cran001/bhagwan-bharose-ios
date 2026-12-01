import Foundation

public final class DrikPanchangaCalculator: Sendable {

    // MARK: - Nested Types

    public struct TithiInfo: Sendable, Equatable {
        public let index: Int
        public let name: String
        public let paksha: Int        // 1=Shukla, 2=Krishna
        public let pakshaName: String // "Shukla" or "Krishna"
        public let elapsedFraction: Double
        public let remainingFraction: Double
    }

    public struct NakshatraInfo: Sendable, Equatable {
        public let index: Int
        public let name: String
        public let remaining: Double
    }

    public struct YogaInfo: Sendable, Equatable {
        public let index: Int
        public let name: String
        public let isInauspicious: Bool
    }

    public struct KaranaInfo: Sendable, Equatable {
        public let index: Int
        public let name: String
        public let isInauspicious: Bool
    }

    public struct MoonPosition: Sendable, Equatable {
        public let longitude: Double
        public let latitude: Double
        public let distance: Double
    }

    public struct LunarMonthInfo: Sendable, Equatable {
        public let index: Int
        public let name: String
        public let isAdhik: Bool
    }

    public enum PolarCondition: String, Sendable, Equatable {
        case normal = "NORMAL"
        case polarDay = "POLAR_DAY"
        case polarNight = "POLAR_NIGHT"
    }

    public enum ChoghadiyaQuality: String, Sendable, Equatable {
        case auspicious = "AUSPICIOUS"
        case neutral = "NEUTRAL"
        case inauspicious = "INAUSPICIOUS"
    }

    public struct ChoghadiyaPeriod: Sendable, Equatable {
        public let name: String
        public let quality: ChoghadiyaQuality
        public let isDay: Bool
        public let startMillis: Int64
        public let endMillis: Int64

        public func remainingMillis(nowMillis: Int64) -> Int64 {
            max(0, endMillis - nowMillis)
        }
    }

    public struct DailyPanchangSnapshot: Sendable, Equatable {
        public let date: String
        public let sunriseUtcHours: Double
        public let sunsetUtcHours: Double
        public let sunriseMillis: Int64
        public let sunsetMillis: Int64
        public let tithi: TithiInfo
        public let tithiEndJd: Double
        public let tithiEndMillis: Int64
        public let nakshatra: NakshatraInfo
        public let nakshatraEndJd: Double
        public let nakshatraEndMillis: Int64
        public let yoga: YogaInfo
        public let karana: KaranaInfo
        public let lunarMonthIndex: Int
        public let lunarMonthName: String
        public let isAdhikMaas: Bool
        public let rahuKaalStart: Int64
        public let rahuKaalEnd: Int64
        public let abhijitStart: Int64
        public let abhijitEnd: Int64
        public let vedicVaar: String
        public let isExtremeLatitude: Bool
        public let polarCondition: PolarCondition
    }

    // MARK: - Constants & Tables

    private static let j2000 = 2451545.0
    private static let degToRad = Double.pi / 180.0
    private static let radToDeg = 180.0 / Double.pi
    private static let ayanamshaJ2000 = 23.8531

    private static let dayChoghadiyaCycle = [
        "Udveg", "Char", "Labh", "Amrit", "Kaal", "Shubh", "Rog"
    ]
    private static let nightChoghadiyaCycle = [
        "Shubh", "Amrit", "Char", "Rog", "Kaal", "Labh", "Udveg"
    ]
    private static let choghadiyaQuality: [String: ChoghadiyaQuality] = [
        "Amrit": .auspicious,
        "Shubh": .auspicious,
        "Labh": .auspicious,
        "Char": .neutral,
        "Udveg": .inauspicious,
        "Rog": .inauspicious,
        "Kaal": .inauspicious
    ]

    private static let tithiNames = [
        "Pratipada", "Dvitiya", "Tritiya", "Chaturthi", "Panchami",
        "Shashthi", "Saptami", "Ashtami", "Navami", "Dashami",
        "Ekadashi", "Dvadashi", "Trayodashi", "Chaturdashi", "Purnima"
    ]

    private static let nakshatraNames = [
        "Ashvini", "Bharani", "Krittika", "Rohini", "Mrigashira",
        "Ardra", "Punarvasu", "Pushya", "Ashlesha", "Magha",
        "Purva Phalguni", "Uttara Phalguni", "Hasta", "Chitra", "Svati",
        "Vishakha", "Anuradha", "Jyeshtha", "Mula", "Purva Ashadha",
        "Uttara Ashadha", "Shravana", "Dhanishta", "Shatabhisha", "Purva Bhadrapada",
        "Uttara Bhadrapada", "Revati"
    ]

    public static let yogaNames = [
        "Vishkambha", "Priti", "Ayushman", "Saubhagya", "Shobhana", "Atiganda",
        "Sukarma", "Dhriti", "Shula", "Ganda", "Vriddhi", "Dhruva", "Vyaghata",
        "Harshana", "Vajra", "Siddhi", "Vyatipata", "Variyan", "Parigha", "Shiva",
        "Siddha", "Sadhya", "Shubha", "Shukla", "Brahma", "Indra", "Vaidhriti"
    ]

    public static let inauspiciousYogas: Set<String> = [
        "Vishkambha", "Atiganda", "Shula", "Ganda", "Vyaghata", "Vajra",
        "Vyatipata", "Parigha", "Vaidhriti"
    ]

    public static let karanaNames = [
        "Bava", "Balava", "Kaulava", "Taitila", "Garaja", "Vanija", "Vishti",
        "Shakuni", "Chatushpada", "Naga", "Kimstughna"
    ]

    public static let inauspiciousKaranas: Set<String> = ["Vishti"]

    private static let lunarMonths = [
        "Chaitra", "Vaishakha", "Jyeshtha", "Ashadha", "Shravana", "Bhadrapada",
        "Ashvina", "Kartika", "Margashirsha", "Pausha", "Magha", "Phalguna"
    ]

    // Meeus Table 47.A: [D, M, M', F, Σl (×10⁻⁶ deg), Σr (×10⁻³ km)]
    private static let moonLonTerms: [[Int]] = [
        [0, 0, 1, 0, 6288774, -20905355],
        [2, 0, -1, 0, 1274027, -3699111],
        [2, 0, 0, 0, 658314, -2955968],
        [0, 0, 2, 0, 213618, -569925],
        [0, 1, 0, 0, -185116, 48888],
        [0, 0, 0, 2, -114332, -3149],
        [2, 0, -2, 0, 58793, 246158],
        [2, -1, -1, 0, 57066, -152138],
        [2, 0, 1, 0, 53322, -170733],
        [2, -1, 0, 0, 45758, -204586],
        [0, 1, -1, 0, -40923, -129620],
        [1, 0, 0, 0, -34720, 108743],
        [0, 1, 1, 0, -30383, 104755],
        [2, 0, 0, -2, 15327, 10321],
        [0, 0, 1, 2, -12528, 0],
        [0, 0, 1, -2, 10980, 79661],
        [4, 0, -1, 0, 10675, -34782],
        [0, 0, 3, 0, 10034, -23210],
        [4, 0, -2, 0, 8548, -21636],
        [2, 1, -1, 0, -7888, 24208],
        [2, 1, 0, 0, -6766, 30824],
        [1, 0, -1, 0, -5163, -8379],
        [1, 1, 0, 0, 4987, -16675],
        [2, -1, 1, 0, 4036, -12831],
        [2, 0, 2, 0, 3994, -10445],
        [4, 0, 0, 0, 3861, -11650],
        [2, 0, -3, 0, 3665, 14403],
        [0, 1, -2, 0, -2689, -7003],
        [2, 0, -1, 2, -2602, 0],
        [2, -1, -2, 0, 2390, 10056],
        [1, 0, 1, 0, -2348, 6322],
        [2, -2, 0, 0, 2236, -9884],
        [0, 1, 2, 0, -2120, 5751],
        [0, 2, 0, 0, -2069, 0],
        [2, -2, -1, 0, 2048, -4950],
        [2, 0, 1, -2, -1773, 4130],
        [2, 0, 0, 2, -1595, 0],
        [4, -1, -1, 0, 1215, -3958],
        [0, 0, 2, 2, -1110, 0],
        [3, 0, -1, 0, -892, 3258],
        [2, 1, 1, 0, -810, 2616],
        [4, -1, -2, 0, 759, -1897],
        [0, 2, -1, 0, -713, -2117],
        [2, 2, -1, 0, -700, 2354],
        [2, 1, -2, 0, 691, 0],
        [2, -1, 0, -2, 596, 0],
        [4, 0, 1, 0, 549, -1423],
        [0, 0, 4, 0, 537, -1117],
        [4, -1, 0, 0, 520, -1571],
        [1, 0, -2, 0, -487, -1739],
        [2, 1, 0, -2, -399, 0],
        [0, 0, 2, -2, -381, -4421],
        [1, 1, 1, 0, 351, 0],
        [3, 0, -2, 0, -340, 0],
        [4, 0, -3, 0, 330, 0],
        [2, -1, 2, 0, 327, 0],
        [0, 2, 1, 0, -323, 1165],
        [1, 1, -1, 0, 299, 0],
        [2, 0, 3, 0, 294, 0]
    ]

    // Meeus Table 47.B: [D, M, M', F, Σb (×10⁻⁶ deg)]
    private static let moonLatTerms: [[Int]] = [
        [0, 0, 0, 1, 5128122],
        [0, 0, 1, 1, 280602],
        [0, 0, 1, -1, 277693],
        [2, 0, 0, -1, 173237],
        [2, 0, -1, 1, 55413],
        [2, 0, -1, -1, 46271],
        [2, 0, 0, 1, 32573],
        [0, 0, 2, 1, 17198],
        [2, 0, 1, -1, 9266],
        [0, 0, 2, -1, 8822],
        [2, -1, 0, -1, 8216],
        [2, 0, -2, -1, 4324],
        [2, 0, 1, 1, 4200],
        [2, 1, 0, -1, -3359],
        [2, -1, -1, 1, 2463],
        [2, -1, 0, 1, 2211],
        [2, -1, -1, -1, 2065],
        [0, 1, -1, -1, -1870],
        [4, 0, -1, -1, 1828],
        [0, 1, 0, 1, -1794],
        [0, 0, 0, 3, -1749],
        [0, 1, -1, 1, -1565],
        [1, 0, 0, 1, -1491],
        [0, 1, 1, 1, -1475],
        [0, 1, 1, -1, -1410],
        [0, 1, 0, -1, -1344],
        [1, 0, 0, -1, -1335],
        [0, 0, 3, 1, 1107],
        [4, 0, 0, -1, 1021],
        [4, 0, -1, 1, 833]
    ]

    public init() {}

    // MARK: - Static Helpers

    public static func gregorianToJulian(year: Int, month: Int, day: Int) -> Double {
        var y = year
        var m = month
        if m <= 2 {
            y -= 1
            m += 12
        }
        let a = y / 100
        let b = 2 - a + a / 4
        return floor(365.25 * Double(y + 4716)) + floor(30.6001 * Double(m + 1)) + Double(day) + Double(b) - 1524.5
    }

    public static func normalizeAngle(_ angle: Double) -> Double {
        var normalized = angle.truncatingRemainder(dividingBy: 360.0)
        if normalized < 0 { normalized += 360.0 }
        return normalized
    }

    public static func getSunLongitude(jd: Double) -> Double {
        let t = (jd - j2000) / 36525.0
        let l0 = 280.46646 + 36000.76983 * t + 0.0003032 * t * t
        let m = 357.52911 + 35999.05029 * t - 0.0001537 * t * t
        let mRad = m * degToRad

        let c = (1.914602 - 0.004817 * t - 0.000014 * t * t) * sin(mRad) +
                (0.019993 - 0.000101 * t) * sin(2.0 * mRad) +
                0.000289 * sin(3.0 * mRad)
        return normalizeAngle(l0 + c)
    }

    public static func calculateSunset(jd: Double, latitude: Double, longitude: Double) -> Double {
        let t = (jd - j2000) / 36525.0
        let l0 = normalizeAngle(280.46646 + 36000.76983 * t + 0.0003032 * t * t)
        let m = normalizeAngle(357.52911 + 35999.05029 * t - 0.0001537 * t * t)
        let e = 0.016708634 - 0.000042037 * t - 0.0000001267 * t * t
        let mRad = m * degToRad
        let center = (1.9146 - 0.004817 * t - 0.000014 * t * t) * sin(mRad) +
                     (0.019993 - 0.000101 * t) * sin(2.0 * mRad) +
                     0.00029 * sin(3.0 * mRad)
        let sunTrueLong = l0 + center
        let omega = 125.04 - 1934.136 * t
        let obliquity0 = 23.0 + (26.0 + (21.448 - 46.815 * t) / 60.0) / 60.0
        let obliquity = obliquity0 + 0.00256 * cos(omega * degToRad)
        let sunAppLong = sunTrueLong - 0.00569 - 0.00478 * sin(omega * degToRad)
        let sunDecl = asin(sin(obliquity * degToRad) * sin(sunAppLong * degToRad)) * radToDeg

        let tanHalfObl = tan(obliquity * degToRad / 2.0)
        let y = tanHalfObl * tanHalfObl
        let l0Rad = l0 * degToRad
        let eot = 4.0 * radToDeg * (
            y * sin(2.0 * l0Rad) - 2.0 * e * sin(mRad)
            + 4.0 * e * y * sin(mRad) * cos(2.0 * l0Rad)
            - 0.5 * y * y * sin(4.0 * l0Rad)
            - 1.25 * e * e * sin(2.0 * mRad)
        )

        let latRad = latitude * degToRad
        let declRad = sunDecl * degToRad
        let altitudeRad = -0.8333 * degToRad
        let cosHa = (sin(altitudeRad) - sin(latRad) * sin(declRad)) / (cos(latRad) * cos(declRad))

        if cosHa < -1.0 { return 20.0 } // Polar day
        if cosHa > 1.0 { return 4.0 }   // Polar night

        let hourAngle = acos(cosHa) * radToDeg
        let solarNoon = 12.0 - eot / 60.0 - longitude / 15.0
        return solarNoon + hourAngle / 15.0
    }

    // MARK: - Core Astronomical Functions

    public func getAyanamsha(jd: Double) -> Double {
        let t = (jd - Self.j2000) / 36525.0
        let precessionArcsec = 5028.796195 * t + 1.1054348 * t * t
        return Self.ayanamshaJ2000 + precessionArcsec / 3600.0
    }

    public func getMoonPosition(jd: Double) -> MoonPosition {
        let t = (jd - Self.j2000) / 36525.0
        let t2 = t * t
        let t3 = t2 * t
        let t4 = t3 * t

        let lp = Self.normalizeAngle(218.3164477 + 481267.88123421 * t - 0.0015786 * t2 + t3 / 538841.0 - t4 / 65194000.0)
        let d = Self.normalizeAngle(297.8501921 + 445267.1114034 * t - 0.0018819 * t2 + t3 / 545868.0 - t4 / 113065000.0)
        let m = Self.normalizeAngle(357.5291092 + 35999.0502909 * t - 0.0001536 * t2 + t3 / 24490000.0)
        let mp = Self.normalizeAngle(134.9633964 + 477198.8675055 * t + 0.0087414 * t2 + t3 / 69699.0 - t4 / 14712000.0)
        let f = Self.normalizeAngle(93.2720950 + 483202.0175233 * t - 0.0036539 * t2 - t3 / 3526000.0 + t4 / 863310000.0)

        let a1 = Self.normalizeAngle(119.75 + 131.849 * t)
        let a2 = Self.normalizeAngle(53.09 + 479264.290 * t)
        let a3 = Self.normalizeAngle(313.45 + 481266.484 * t)

        let e = 1.0 - 0.002516 * t - 0.0000074 * t2
        let e2 = e * e

        let dR = d * Self.degToRad
        let mR = m * Self.degToRad
        let mpR = mp * Self.degToRad
        let fR = f * Self.degToRad

        var sigmaL = 0.0
        var sigmaR = 0.0
        for term in Self.moonLonTerms {
            let arg = Double(term[0]) * dR + Double(term[1]) * mR + Double(term[2]) * mpR + Double(term[3]) * fR
            let eFactor: Double
            switch abs(term[1]) {
            case 1: eFactor = e
            case 2: eFactor = e2
            default: eFactor = 1.0
            }
            sigmaL += Double(term[4]) * eFactor * sin(arg)
            sigmaR += Double(term[5]) * eFactor * cos(arg)
        }

        let a1R = a1 * Self.degToRad
        let a2R = a2 * Self.degToRad
        let a3R = a3 * Self.degToRad
        sigmaL += 3958.0 * sin(a1R)
        sigmaL += 1962.0 * sin(lp * Self.degToRad - fR)
        sigmaL += 318.0 * sin(a2R)

        var sigmaB = 0.0
        for term in Self.moonLatTerms {
            let arg = Double(term[0]) * dR + Double(term[1]) * mR + Double(term[2]) * mpR + Double(term[3]) * fR
            let eFactor: Double
            switch abs(term[1]) {
            case 1: eFactor = e
            case 2: eFactor = e2
            default: eFactor = 1.0
            }
            sigmaB += Double(term[4]) * eFactor * sin(arg)
        }

        sigmaB += -2235.0 * sin(lp * Self.degToRad)
        sigmaB += 382.0 * sin(a3R)
        sigmaB += 175.0 * sin(a1R - fR)
        sigmaB += 175.0 * sin(a1R + fR)
        sigmaB += 127.0 * sin(lp * Self.degToRad - mpR)
        sigmaB += -115.0 * sin(lp * Self.degToRad + mpR)

        let moonLong = Self.normalizeAngle(lp + sigmaL / 1_000_000.0)
        let moonLat = sigmaB / 1_000_000.0
        let moonDistKm = 385000.56 + sigmaR / 1000.0

        return MoonPosition(longitude: moonLong, latitude: moonLat, distance: moonDistKm)
    }

    public func getMoonLongitude(jd: Double) -> Double {
        getMoonPosition(jd: jd).longitude
    }

    public func getTopocentricMoonLongitude(jd: Double, latitude: Double, longitude: Double) -> Double {
        let moon = getMoonPosition(jd: jd)
        let moonLongRad = moon.longitude * Self.degToRad
        let moonLatRad = moon.latitude * Self.degToRad

        let sinPi = 6378.14 / moon.distance
        let parallaxRad = asin(sinPi)

        let latRad = latitude * Self.degToRad
        let u = atan(0.99664719 * tan(latRad))
        let rhoSinPhi = 0.99664719 * sin(u)
        let rhoCosPhi = cos(u)

        let t = (jd - Self.j2000) / 36525.0
        let gmst = Self.normalizeAngle(280.46061837 + 360.98564736629 * (jd - Self.j2000) + 0.000387933 * t * t - t * t * t / 38710000.0)
        let lst = Self.normalizeAngle(gmst + longitude)
        let lstRad = lst * Self.degToRad

        let obliquity = 23.0 + 26.0 / 60.0 + 21.448 / 3600.0 - 46.815 / 3600.0 * t
        let oblRad = obliquity * Self.degToRad

        let sinRA = sin(moonLongRad) * cos(oblRad) - tan(moonLatRad) * sin(oblRad)
        let cosRA = cos(moonLongRad)
        let moonRA = atan2(sinRA, cosRA)
        let moonDec = asin(sin(moonLatRad) * cos(oblRad) + cos(moonLatRad) * sin(oblRad) * sin(moonLongRad))

        let H = lstRad - moonRA
        let deltaRA = atan2(
            -rhoCosPhi * sin(parallaxRad) * sin(H),
            cos(moonDec) - rhoCosPhi * sin(parallaxRad) * cos(H)
        )
        let moonDecTopo = atan2(
            (sin(moonDec) - rhoSinPhi * sin(parallaxRad)) * cos(deltaRA),
            cos(moonDec) - rhoCosPhi * sin(parallaxRad) * cos(H)
        )
        let moonRATopo = moonRA + deltaRA

        let sinLambda = sin(moonRATopo) * cos(oblRad) + tan(moonDecTopo) * sin(oblRad)
        let cosLambda = cos(moonRATopo)
        let topoLong = atan2(sinLambda, cosLambda) * Self.radToDeg

        return Self.normalizeAngle(topoLong)
    }

    public func getElongation(jd: Double) -> Double {
        let ayanamsha = getAyanamsha(jd: jd)
        let sunLong = Self.getSunLongitude(jd: jd) - ayanamsha
        let moonLong = getMoonLongitude(jd: jd) - ayanamsha
        return Self.normalizeAngle(moonLong - sunLong)
    }

    private func getEffectiveMoonSidereal(jd: Double, lat: Double? = nil, lon: Double? = nil) -> Double {
        let moonTropical: Double
        if let lat, let lon {
            moonTropical = getTopocentricMoonLongitude(jd: jd, latitude: lat, longitude: lon)
        } else {
            moonTropical = getMoonLongitude(jd: jd)
        }
        return moonTropical - getAyanamsha(jd: jd)
    }

    public func calculateTithi(jd: Double, lat: Double? = nil, lon: Double? = nil) -> TithiInfo {
        let ayanamsha = getAyanamsha(jd: jd)
        let sunLong = Self.getSunLongitude(jd: jd) - ayanamsha
        let moonLong = getMoonLongitude(jd: jd) - ayanamsha
        let diff = Self.normalizeAngle(moonLong - sunLong)
        let tithiIndex = Int(diff / 12.0)
        let elapsed = diff.truncatingRemainder(dividingBy: 12.0) / 12.0

        let paksha = tithiIndex < 15 ? 1 : 2
        let pakshaName = paksha == 1 ? "Shukla" : "Krishna"
        let name = tithiIndex == 29 ? "Amavasya" : Self.tithiNames[tithiIndex % 15]

        return TithiInfo(
            index: tithiIndex,
            name: name,
            paksha: paksha,
            pakshaName: pakshaName,
            elapsedFraction: elapsed,
            remainingFraction: 1.0 - elapsed
        )
    }

    public func calculateNakshatra(jd: Double, lat: Double? = nil, lon: Double? = nil) -> NakshatraInfo {
        let moonLong = Self.normalizeAngle(getEffectiveMoonSidereal(jd: jd, lat: lat, lon: lon))
        let nakshatraIndex = Int(moonLong / 13.333333) % 27
        let nakshatraRemaining = moonLong.truncatingRemainder(dividingBy: 13.333333) / 13.333333
        return NakshatraInfo(index: nakshatraIndex, name: Self.nakshatraNames[nakshatraIndex], remaining: nakshatraRemaining)
    }

    public func calculateYoga(jd: Double, lat: Double? = nil, lon: Double? = nil) -> YogaInfo {
        let sunLong = Self.getSunLongitude(jd: jd) - getAyanamsha(jd: jd)
        let moonLong = getEffectiveMoonSidereal(jd: jd, lat: lat, lon: lon)
        let yoga = Self.normalizeAngle(sunLong + moonLong)
        let index = Int(yoga / 13.333333) % 27
        let name = Self.yogaNames[index]
        return YogaInfo(index: index, name: name, isInauspicious: Self.inauspiciousYogas.contains(name))
    }

    public func calculateKarana(jd: Double, lat: Double? = nil, lon: Double? = nil) -> KaranaInfo {
        let sunLong = Self.getSunLongitude(jd: jd) - getAyanamsha(jd: jd)
        let moonLong = getEffectiveMoonSidereal(jd: jd, lat: lat, lon: lon)
        let elongation = Self.normalizeAngle(moonLong - sunLong)
        let karanaIndex = min(59, max(0, Int(elongation / 6.0)))

        let name: String
        switch karanaIndex {
        case 0: name = Self.karanaNames[10]
        case 1...56: name = Self.karanaNames[(karanaIndex - 1) % 7]
        case 57: name = Self.karanaNames[7]
        case 58: name = Self.karanaNames[8]
        case 59: name = Self.karanaNames[9]
        default: name = Self.karanaNames[0]
        }
        return KaranaInfo(index: karanaIndex, name: name, isInauspicious: Self.inauspiciousKaranas.contains(name))
    }

    public func calculateLunarMonthInfo(jd: Double) -> LunarMonthInfo {
        let sunLong = Self.getSunLongitude(jd: jd) - getAyanamsha(jd: jd)
        let rawSolarMonth = Int(Self.normalizeAngle(sunLong) / 30.0)

        func elongation(_ t: Double) -> Double {
            let sl = Self.getSunLongitude(jd: t) - getAyanamsha(jd: t)
            let ml = getMoonLongitude(jd: t) - getAyanamsha(jd: t)
            return Self.normalizeAngle(ml - sl)
        }

        var lo = jd - 30.0
        var hi = jd
        for _ in 0..<60 {
            let mid = (lo + hi) / 2.0
            if elongation(mid) > 180.0 { lo = mid } else { hi = mid }
        }
        let prevAmavasya = (lo + hi) / 2.0

        var lo2 = jd
        var hi2 = jd + 30.0
        for _ in 0..<60 {
            let mid = (lo2 + hi2) / 2.0
            if elongation(mid) > 180.0 { lo2 = mid } else { hi2 = mid }
        }
        let nextAmavasya = (lo2 + hi2) / 2.0

        let sunAtPrev = Self.getSunLongitude(jd: prevAmavasya) - getAyanamsha(jd: prevAmavasya)
        let sunAtNext = Self.getSunLongitude(jd: nextAmavasya) - getAyanamsha(jd: nextAmavasya)
        let solarMonthAtPrev = Int(Self.normalizeAngle(sunAtPrev) / 30.0)
        let solarMonthAtNext = Int(Self.normalizeAngle(sunAtNext) / 30.0)

        let isAdhik = (solarMonthAtPrev == solarMonthAtNext)
        let lunarIdx = isAdhik ? (solarMonthAtNext + 1) % 12 : (rawSolarMonth + 1) % 12
        let baseName = Self.lunarMonths[lunarIdx]
        let displayName = isAdhik ? "Adhik \(baseName)" : baseName

        return LunarMonthInfo(index: lunarIdx, name: displayName, isAdhik: isAdhik)
    }

    public func calculateSunrise(jd: Double, latitude: Double, longitude: Double) -> Double {
        let sunriseEstimate = calculateSunrisePass(jd: jd, latitude: latitude, longitude: longitude)
        let sunriseJdEstimate = jd + (sunriseEstimate - 12.0) / 24.0
        return calculateSunrisePass(jd: sunriseJdEstimate, latitude: latitude, longitude: longitude)
    }

    private func calculateSunrisePass(jd: Double, latitude: Double, longitude: Double) -> Double {
        let t = (jd - Self.j2000) / 36525.0
        let l0 = Self.normalizeAngle(280.46646 + 36000.76983 * t + 0.0003032 * t * t)
        let m = Self.normalizeAngle(357.52911 + 35999.05029 * t - 0.0001537 * t * t)
        let e = 0.016708634 - 0.000042037 * t - 0.0000001267 * t * t

        let mRad = m * Self.degToRad
        let center = (1.9146 - 0.004817 * t - 0.000014 * t * t) * sin(mRad) +
                     (0.019993 - 0.000101 * t) * sin(2.0 * mRad) +
                     0.00029 * sin(3.0 * mRad)
        let sunTrueLong = l0 + center

        let omega = 125.04 - 1934.136 * t
        let obliquity0 = 23.0 + (26.0 + (21.448 - 46.815 * t) / 60.0) / 60.0
        let obliquity = obliquity0 + 0.00256 * cos(omega * Self.degToRad)

        let sunAppLong = sunTrueLong - 0.00569 - 0.00478 * sin(omega * Self.degToRad)
        let sunDecl = asin(sin(obliquity * Self.degToRad) * sin(sunAppLong * Self.degToRad)) * Self.radToDeg

        let tanHalfObl = tan(obliquity * Self.degToRad / 2.0)
        let y = tanHalfObl * tanHalfObl
        let l0Rad = l0 * Self.degToRad
        let eot = 4.0 * Self.radToDeg * (
            y * sin(2.0 * l0Rad) - 2.0 * e * sin(mRad)
            + 4.0 * e * y * sin(mRad) * cos(2.0 * l0Rad)
            - 0.5 * y * y * sin(4.0 * l0Rad)
            - 1.25 * e * e * sin(2.0 * mRad)
        )

        let latRad = latitude * Self.degToRad
        let declRad = sunDecl * Self.degToRad
        let altitudeRad = -0.8333 * Self.degToRad
        let cosHa = (sin(altitudeRad) - sin(latRad) * sin(declRad)) / (cos(latRad) * cos(declRad))

        if cosHa < -1.0 { return 0.0 }
        if cosHa > 1.0 { return 24.0 }

        let hourAngle = acos(cosHa) * Self.radToDeg
        let solarNoon = 12.0 - eot / 60.0 - longitude / 15.0
        return solarNoon - hourAngle / 15.0
    }

    public func computeAbhijitMuhurta(
        year: Int,
        month: Int,
        day: Int,
        latitude: Double,
        longitude: Double
    ) -> (Double, Double) {
        let jd = Self.gregorianToJulian(year: year, month: month, day: day)
        let sunrise = calculateSunrise(jd: jd, latitude: latitude, longitude: longitude)
        let sunset = Self.calculateSunset(jd: jd, latitude: latitude, longitude: longitude)
        let dayDuration = sunset - sunrise
        let midday = (sunrise + sunset) / 2.0
        let muhurtaDuration = dayDuration / 15.0
        return (midday - muhurtaDuration / 2.0, midday + muhurtaDuration / 2.0)
    }

    public func calculateChoghadiya(
        year: Int,
        month: Int,
        day: Int,
        latitude: Double,
        longitude: Double
    ) -> [ChoghadiyaPeriod] {
        let jd = Self.gregorianToJulian(year: year, month: month, day: day)
        let sunrise = calculateSunrise(jd: jd, latitude: latitude, longitude: longitude)
        let sunset = Self.calculateSunset(jd: jd, latitude: latitude, longitude: longitude)
        let nextSunrise = calculateSunrise(jd: jd + 1.0, latitude: latitude, longitude: longitude)

        guard sunrise.isFinite, sunset.isFinite, nextSunrise.isFinite else { return [] }
        if isPolarSentinel(sunrise: sunrise, sunset: sunset) || isPolarSentinel(sunrise: nextSunrise, sunset: sunset) {
            return []
        }

        let sunsetHours = sunset < sunrise ? sunset + 24.0 : sunset
        let nextSunriseHours = (nextSunrise + 24.0 > sunsetHours) ? nextSunrise + 24.0 : nextSunrise + 48.0

        var utcCal = Calendar(identifier: .gregorian)
        utcCal.timeZone = TimeZone(identifier: "UTC")!
        let date = utcCal.date(from: DateComponents(year: year, month: month, day: day, hour: 0, minute: 0, second: 0)) ?? Date()
        let weekday = utcCal.component(.weekday, from: date) - 1 // 0=Sun ... 6=Sat

        func periods(
            startHours: Double,
            endHours: Double,
            cycle: [String],
            offset: Int,
            isDay: Bool
        ) -> [ChoghadiyaPeriod] {
            let slot = (endHours - startHours) / 8.0
            return (0..<8).map { index in
                let name = cycle[(offset + index) % cycle.count]
                return ChoghadiyaPeriod(
                    name: name,
                    quality: Self.choghadiyaQuality[name] ?? .neutral,
                    isDay: isDay,
                    startMillis: utcHoursToMillis(midnightJd: jd, utcHours: startHours + Double(index) * slot),
                    endMillis: utcHoursToMillis(midnightJd: jd, utcHours: startHours + Double(index + 1) * slot)
                )
            }
        }

        return periods(startHours: sunrise, endHours: sunsetHours, cycle: Self.dayChoghadiyaCycle, offset: (weekday * 3) % 7, isDay: true)
            + periods(startHours: sunsetHours, endHours: nextSunriseHours, cycle: Self.nightChoghadiyaCycle, offset: (weekday * 2) % 7, isDay: false)
    }

    public func currentChoghadiya(
        nowMillis: Int64,
        year: Int,
        month: Int,
        day: Int,
        latitude: Double,
        longitude: Double
    ) -> ChoghadiyaPeriod? {
        var utcCal = Calendar(identifier: .gregorian)
        utcCal.timeZone = TimeZone(identifier: "UTC")!
        guard let date = utcCal.date(from: DateComponents(year: year, month: month, day: day)),
              let prevDate = utcCal.date(byAdding: .day, value: -1, to: date) else {
            return nil
        }

        let prevY = utcCal.component(.year, from: prevDate)
        let prevM = utcCal.component(.month, from: prevDate)
        let prevD = utcCal.component(.day, from: prevDate)

        let combined = calculateChoghadiya(year: prevY, month: prevM, day: prevD, latitude: latitude, longitude: longitude)
            + calculateChoghadiya(year: year, month: month, day: day, latitude: latitude, longitude: longitude)

        return combined.first { nowMillis >= $0.startMillis && nowMillis < $0.endMillis }
    }

    private func utcHoursToMillis(midnightJd: Double, utcHours: Double) -> Int64 {
        Int64(((midnightJd + utcHours / 24.0 - 2440587.5) * 86_400_000.0))
    }

    private func isPolarSentinel(sunrise: Double, sunset: Double) -> Bool {
        (sunrise == 0.0 && sunset == 20.0) || (sunrise == 24.0 && sunset == 4.0)
    }

    private func findNextTithiBoundaryJd(currentJd: Double) -> Double {
        let ayanamsha0 = getAyanamsha(jd: currentJd)
        let sunLong0 = Self.getSunLongitude(jd: currentJd) - ayanamsha0
        let moonLong0 = getMoonLongitude(jd: currentJd) - ayanamsha0
        let elong0 = Self.normalizeAngle(moonLong0 - sunLong0)

        var nextBoundary = ceil(elong0 / 12.0) * 12.0
        if nextBoundary <= elong0 + 0.001 {
            nextBoundary += 12.0
        }
        nextBoundary = nextBoundary.truncatingRemainder(dividingBy: 360.0)

        let estimatedDays = Self.normalizeAngle(nextBoundary - elong0) / 12.2
        var low = currentJd
        var high = currentJd + min(1.5, max(0.5, estimatedDays)) + 0.2
        let currentSide = Int(elong0 / 12.0)

        for _ in 0..<60 {
            let mid = (low + high) / 2.0
            let ayanamsha = getAyanamsha(jd: mid)
            let sunL = Self.getSunLongitude(jd: mid) - ayanamsha
            let moonL = getMoonLongitude(jd: mid) - ayanamsha
            let elong = Self.normalizeAngle(moonL - sunL)
            let testSide = Int(elong / 12.0)
            if testSide == currentSide { low = mid } else { high = mid }
        }
        return (low + high) / 2.0
    }

    private func findNakshatraEndJd(currentJd: Double, lat: Double? = nil, lon: Double? = nil) -> Double {
        let currentNakshatra = calculateNakshatra(jd: currentJd, lat: lat, lon: lon).index
        var low = currentJd
        var high = currentJd + 2.0
        for _ in 0..<50 {
            let mid = (low + high) / 2.0
            if calculateNakshatra(jd: mid, lat: lat, lon: lon).index == currentNakshatra {
                low = mid
            } else {
                high = mid
            }
        }
        return high
    }

    public func calculateDailyPanchang(
        year: Int,
        month: Int,
        day: Int,
        latitude: Double,
        longitude: Double
    ) -> DailyPanchangSnapshot {
        let jd = Self.gregorianToJulian(year: year, month: month, day: day)
        let sunrise = calculateSunrise(jd: jd, latitude: latitude, longitude: longitude)
        let sunset = Self.calculateSunset(jd: jd, latitude: latitude, longitude: longitude)
        let sunriseJd = jd + sunrise / 24.0

        let tithi = calculateTithi(jd: sunriseJd, lat: latitude, lon: longitude)
        let nakshatra = calculateNakshatra(jd: sunriseJd, lat: latitude, lon: longitude)
        let yoga = calculateYoga(jd: sunriseJd, lat: latitude, lon: longitude)
        let karana = calculateKarana(jd: sunriseJd, lat: latitude, lon: longitude)
        let lunarMonthInfo = calculateLunarMonthInfo(jd: sunriseJd)

        let isExtreme = abs(latitude) > 60.0
        let polarCondition: PolarCondition
        if sunrise <= 0.01 && sunset >= 23.99 {
            polarCondition = .polarDay
        } else if sunrise >= 23.99 {
            polarCondition = .polarNight
        } else {
            polarCondition = .normal
        }

        let midnightJd = jd
        let sunriseEpochMillis = utcHoursToMillis(midnightJd: midnightJd, utcHours: sunrise)
        let sunsetEpochMillis = utcHoursToMillis(midnightJd: midnightJd, utcHours: sunset)

        let tithiEndJd = findNextTithiBoundaryJd(currentJd: sunriseJd)
        let tithiEndMillis = Int64((tithiEndJd - 2440587.5) * 86_400_000.0)
        let nakshatraEndJd = findNakshatraEndJd(currentJd: sunriseJd, lat: latitude, lon: longitude)
        let nakshatraEndMillis = Int64((nakshatraEndJd - 2440587.5) * 86_400_000.0)

        let dayDuration = sunset - sunrise
        let oneEighth = dayDuration / 8.0

        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone.current
        let dateObj = cal.date(from: DateComponents(year: year, month: month, day: day, hour: 0, minute: 0, second: 0)) ?? Date()
        let dayOfWeek = cal.component(.weekday, from: dateObj) // 1=Sun, 2=Mon, ..., 7=Sat

        let rahuSlot: Int
        switch dayOfWeek {
        case 2: rahuSlot = 2 // Monday
        case 3: rahuSlot = 7 // Tuesday
        case 4: rahuSlot = 5 // Wednesday
        case 5: rahuSlot = 6 // Thursday
        case 6: rahuSlot = 4 // Friday
        case 7: rahuSlot = 3 // Saturday
        case 1: rahuSlot = 8 // Sunday
        default: rahuSlot = 2
        }

        let rahuStartUtc = sunrise + Double(rahuSlot - 1) * oneEighth
        let rahuEndUtc = rahuStartUtc + oneEighth
        let rahuStartMillis = utcHoursToMillis(midnightJd: midnightJd, utcHours: rahuStartUtc)
        let rahuEndMillis = utcHoursToMillis(midnightJd: midnightJd, utcHours: rahuEndUtc)

        let (abhijitStartUtc, abhijitEndUtc) = computeAbhijitMuhurta(
            year: year,
            month: month,
            day: day,
            latitude: latitude,
            longitude: longitude
        )
        let abhijitStartMillis = utcHoursToMillis(midnightJd: midnightJd, utcHours: abhijitStartUtc)
        let abhijitEndMillis = utcHoursToMillis(midnightJd: midnightJd, utcHours: abhijitEndUtc)

        let vaar = ["Ravivar", "Somvar", "Mangalvar", "Budhvar", "Guruvar", "Shukravar", "Shanivar"]
        let vedicVaar = vaar[min(6, max(0, dayOfWeek - 1))]

        return DailyPanchangSnapshot(
            date: String(format: "%04d-%02d-%02d", year, month, day),
            sunriseUtcHours: sunrise,
            sunsetUtcHours: sunset,
            sunriseMillis: sunriseEpochMillis,
            sunsetMillis: sunsetEpochMillis,
            tithi: tithi,
            tithiEndJd: tithiEndJd,
            tithiEndMillis: tithiEndMillis,
            nakshatra: nakshatra,
            nakshatraEndJd: nakshatraEndJd,
            nakshatraEndMillis: nakshatraEndMillis,
            yoga: yoga,
            karana: karana,
            lunarMonthIndex: lunarMonthInfo.index,
            lunarMonthName: lunarMonthInfo.name,
            isAdhikMaas: lunarMonthInfo.isAdhik,
            rahuKaalStart: rahuStartMillis,
            rahuKaalEnd: rahuEndMillis,
            abhijitStart: abhijitStartMillis,
            abhijitEnd: abhijitEndMillis,
            vedicVaar: vedicVaar,
            isExtremeLatitude: isExtreme,
            polarCondition: polarCondition
        )
    }

    public func getEkadashiName(siderealSunLong: Double, paksha: String, isAdhikMaas: Bool = false) -> String {
        if isAdhikMaas {
            return paksha == "Shukla" ? "Padmini" : "Parama"
        }
        let names = [
            ["Varuthini", "Mohini"],        // 0 = Mesha
            ["Apara", "Pandava Nirjala"],   // 1 = Vrishabha
            ["Yogini", "Sayana"],           // 2 = Mithuna
            ["Kamika", "Pavitropana"],      // 3 = Karka
            ["Annada", "Parshva"],          // 4 = Simha
            ["Indira", "Pashankusha"],      // 5 = Kanya
            ["Rama", "Utthana"],            // 6 = Tula
            ["Utpanna", "Mokshada"],        // 7 = Vrischika
            ["Saphala", "Putrada"],         // 8 = Dhanu
            ["Sat-tila", "Bhaimi"],         // 9 = Makara
            ["Vijaya", "Amalaki"],          // 10 = Kumbha
            ["Papmochani", "Kamada"]        // 11 = Meena
        ]
        let rawSolarMonth = min(11, max(0, Int(Self.normalizeAngle(siderealSunLong) / 30.0)))
        let effectiveSolarMonth: Int
        if paksha == "Krishna" {
            let posInMonth = Self.normalizeAngle(siderealSunLong).truncatingRemainder(dividingBy: 30.0)
            effectiveSolarMonth = posInMonth >= 15.0 ? (rawSolarMonth + 1) % 12 : rawSolarMonth
        } else {
            effectiveSolarMonth = rawSolarMonth
        }
        return paksha == "Krishna" ? names[effectiveSolarMonth][0] : names[effectiveSolarMonth][1]
    }

    public func calculateMonth(year: Int, month: Int, location: Location) -> [VaishnavaEventData] {
        var events: [VaishnavaEventData] = []
        let zone = TimeZone(identifier: location.timezone) ?? TimeZone.current
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = zone

        guard let firstDayDate = cal.date(from: DateComponents(year: year, month: month, day: 1)),
              let range = cal.range(of: .day, in: .month, for: firstDayDate) else {
            return []
        }

        for day in range {
            guard let dayDate = cal.date(from: DateComponents(year: year, month: month, day: day, hour: 0, minute: 0, second: 0)) else {
                continue
            }
            let dayMillis = Int64(dayDate.timeIntervalSince1970 * 1000.0)
            let jd = Self.gregorianToJulian(year: year, month: month, day: day)
            let sunrise = calculateSunrise(jd: jd, latitude: location.latitude, longitude: location.longitude)
            let sunriseJd = jd + sunrise / 24.0

            let tithi = calculateTithi(jd: sunriseJd, lat: location.latitude, lon: location.longitude)
            let lunarMonthInfo = calculateLunarMonthInfo(jd: sunriseJd)
            let lunarMonth = lunarMonthInfo.index

            let isEkadashiAtSunrise = (tithi.index == 10 || tithi.index == 25)
            if isEkadashiAtSunrise {
                let isViddha = tithi.elapsedFraction < (1.0 / 15.0)
                let nextDayJd = jd + 1.0
                let nextSunrise = calculateSunrise(jd: nextDayJd, latitude: location.latitude, longitude: location.longitude)
                let nextSunriseJd = nextDayJd + nextSunrise / 24.0
                let nextTithi = calculateTithi(jd: nextSunriseJd, lat: location.latitude, lon: location.longitude)
                let nextDayAlsoEkadashi = (nextTithi.index == 10 || nextTithi.index == 25)

                let shouldObserve = !(isViddha && nextDayAlsoEkadashi)
                if shouldObserve {
                    let paksha = tithi.index <= 14 ? "Shukla" : "Krishna"
                    let sunLongSidereal = Self.getSunLongitude(jd: sunriseJd) - getAyanamsha(jd: sunriseJd)
                    let ekadashiName = getEkadashiName(
                        siderealSunLong: Self.normalizeAngle(sunLongSidereal),
                        paksha: paksha,
                        isAdhikMaas: lunarMonthInfo.isAdhik
                    )

                    let paranaDayJd = jd + 1.0
                    let paranaSunrise = calculateSunrise(jd: paranaDayJd, latitude: location.latitude, longitude: location.longitude)
                    let paranaSunriseJd = paranaDayJd + paranaSunrise / 24.0
                    let dvadashiIdx = calculateTithi(jd: paranaSunriseJd, lat: location.latitude, lon: location.longitude).index

                    var dvadashiStartLow = paranaSunriseJd - 1.5
                    var dvadashiStartHigh = paranaSunriseJd
                    for _ in 0..<50 {
                        let mid = (dvadashiStartLow + dvadashiStartHigh) / 2.0
                        if calculateTithi(jd: mid, lat: location.latitude, lon: location.longitude).index == dvadashiIdx {
                            dvadashiStartHigh = mid
                        } else {
                            dvadashiStartLow = mid
                        }
                    }
                    let dvadashiStartJd = (dvadashiStartLow + dvadashiStartHigh) / 2.0

                    var dvadashiEndLow = paranaSunriseJd
                    var dvadashiEndHigh = paranaSunriseJd + 1.5
                    for _ in 0..<50 {
                        let mid = (dvadashiEndLow + dvadashiEndHigh) / 2.0
                        if calculateTithi(jd: mid, lat: location.latitude, lon: location.longitude).index == dvadashiIdx {
                            dvadashiEndLow = mid
                        } else {
                            dvadashiEndHigh = mid
                        }
                    }
                    let dvadashiEndJd = (dvadashiEndLow + dvadashiEndHigh) / 2.0

                    let dvadashiTotalDuration = dvadashiEndJd - dvadashiStartJd
                    let hariVasaraEndJd = dvadashiStartJd + dvadashiTotalDuration / 4.0

                    let paranaSunset = Self.calculateSunset(jd: paranaDayJd, latitude: location.latitude, longitude: location.longitude)
                    let dayLengthHours = paranaSunset - paranaSunrise
                    let oneThirdDaylightJd = paranaSunriseJd + (dayLengthHours / 3.0) / 24.0

                    let paranaStartJd = max(paranaSunriseJd, hariVasaraEndJd)
                    let paranaEndJd = min(dvadashiEndJd, oneThirdDaylightJd)

                    let rawStart = Date(timeIntervalSince1970: (paranaStartJd - 2440587.5) * 86_400.0)
                    let rawEnd = Date(timeIntervalSince1970: (paranaEndJd - 2440587.5) * 86_400.0)
                    let paranaYMD = cal.dateComponents([.year, .month, .day], from: rawStart)

                    let (calibratedStart, calibratedEnd) = ParanaCalibrationTable.applyCalibration(
                        rawStart: rawStart,
                        rawEnd: rawEnd,
                        ekadashiName: ekadashiName,
                        paranaYear: paranaYMD.year ?? year,
                        paranaMonth: paranaYMD.month ?? month,
                        paranaDay: paranaYMD.day ?? day,
                        location: location
                    )

                    let paranaStartMillis = Int64(calibratedStart.timeIntervalSince1970 * 1000.0)
                    let paranaEndMillis = Int64(calibratedEnd.timeIntervalSince1970 * 1000.0)

                    events.append(VaishnavaEventData(
                        dateMillis: dayMillis,
                        eventName: "\(ekadashiName) Ekadashi",
                        eventType: "Ekadashi",
                        description: lunarMonthInfo.isAdhik
                            ? "\(paksha) Paksha Ekadashi in \(lunarMonthInfo.name) (Purushottam Maas) - Highly meritorious fast"
                            : "\(paksha) Paksha Ekadashi - Fasting day dedicated to Lord Vishnu",
                        fastingGuidelines: lunarMonthInfo.isAdhik
                            ? "Adhik Maas Ekadashi carries extra spiritual merit. Complete fasting or fruits and milk only. No grains or beans."
                            : "Complete fasting or fruits and milk only. No grains or beans.",
                        paranaStartTimeMillis: paranaStartMillis,
                        paranaEndTimeMillis: paranaEndMillis,
                        isMajorEvent: true
                    ))
                }
            }

            if tithi.index == 14 {
                events.append(VaishnavaEventData(
                    dateMillis: dayMillis,
                    eventName: lunarMonthInfo.isAdhik ? "Adhik Purnima" : "Purnima",
                    eventType: "Tithi",
                    description: "Full Moon Day - \(lunarMonthInfo.name) month",
                    isMajorEvent: false
                ))

                if lunarMonth == 11, (2...3).contains(month) {
                    events.append(VaishnavaEventData(
                        dateMillis: dayMillis,
                        eventName: "Gaura Purnima",
                        eventType: "Festival",
                        description: "Appearance of Sri Chaitanya Mahaprabhu",
                        fastingGuidelines: "Fast till moonrise",
                        isMajorEvent: true
                    ))
                }
            }

            if tithi.index == 29 {
                events.append(VaishnavaEventData(
                    dateMillis: dayMillis,
                    eventName: "Amavasya",
                    eventType: "Tithi",
                    description: "New Moon Day - \(lunarMonthInfo.name) month",
                    isMajorEvent: false
                ))
            }

            let normalizedKrishnaMonth = tithi.pakshaName == "Krishna" ? (lunarMonth + 11) % 12 : lunarMonth
            let isShravanaAshtami = tithi.index == 22 &&
                (lunarMonth == 4 || normalizedKrishnaMonth == 4) &&
                (7...9).contains(month)

            if isShravanaAshtami {
                events.append(VaishnavaEventData(
                    dateMillis: dayMillis,
                    eventName: "Sri Krishna Janmashtami",
                    eventType: "Appearance",
                    description: "Appearance day of Lord Krishna",
                    fastingGuidelines: "Fast till midnight",
                    isMajorEvent: true
                ))
            }
        }

        return events.sorted { $0.dateMillis < $1.dateMillis }
    }
}
