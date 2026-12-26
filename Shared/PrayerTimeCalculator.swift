import Foundation

/// Offline astronomical prayer time & Qibla calculator following Umm al-Qura (Makkah) convention.
/// Zero network or third-party API dependency.
struct PrayerTimesResult: Equatable {
    let fajr: Date
    let sunrise: Date
    let dhuhr: Date
    let asr: Date
    let maghrib: Date
    let isha: Date

    struct Entry: Identifiable, Equatable {
        let id: String
        let name: String
        let time: Date
        let icon: String
    }

    var allEntries: [Entry] {
        [
            Entry(id: "fajr", name: "الفجر", time: fajr, icon: "sunrise.fill"),
            Entry(id: "sunrise", name: "الشروق", time: sunrise, icon: "sun.horizon.fill"),
            Entry(id: "dhuhr", name: "الظهر", time: dhuhr, icon: "sun.max.fill"),
            Entry(id: "asr", name: "العصر", time: asr, icon: "sun.min.fill"),
            Entry(id: "maghrib", name: "المغرب", time: maghrib, icon: "sunset.fill"),
            Entry(id: "isha", name: "العشاء", time: isha, icon: "moon.stars.fill")
        ]
    }

    func nextPrayer(after now: Date = Date()) -> (entry: Entry, isTomorrow: Bool) {
        let obligatory = allEntries.filter { $0.id != "sunrise" }
        if let upcoming = obligatory.first(where: { $0.time > now }) {
            return (upcoming, false)
        }
        let tomorrowFajr = fajr.addingTimeInterval(24 * 3600)
        return (Entry(id: "fajr", name: "الفجر", time: tomorrowFajr, icon: "sunrise.fill"), true)
    }
}

enum PrayerTimeCalculator {
    /// Coordinates of the Holy Kaaba in Makkah al-Mukarramah.
    static let kaabaLatitude = 21.422487
    static let kaabaLongitude = 39.826206

    /// Great-circle Qibla bearing clockwise from true North in degrees [0, 360).
    static func qiblaBearing(latitude: Double, longitude: Double) -> Double {
        let lat1 = degreesToRadians(latitude)
        let lon1 = degreesToRadians(longitude)
        let lat2 = degreesToRadians(kaabaLatitude)
        let lon2 = degreesToRadians(kaabaLongitude)
        let dLon = lon2 - lon1

        let y = sin(dLon) * cos(lat2)
        let x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLon)
        let bearing = radiansToDegrees(atan2(y, x))
        return (bearing + 360.0).truncatingRemainder(dividingBy: 360.0)
    }

    /// Great-circle distance to Makkah in kilometers.
    static func distanceToMakkahKm(latitude: Double, longitude: Double) -> Double {
        let earthRadiusKm = 6371.0
        let lat1 = degreesToRadians(latitude)
        let lon1 = degreesToRadians(longitude)
        let lat2 = degreesToRadians(kaabaLatitude)
        let lon2 = degreesToRadians(kaabaLongitude)

        let dLat = lat2 - lat1
        let dLon = lon2 - lon1
        let a = sin(dLat / 2) * sin(dLat / 2) +
            cos(lat1) * cos(lat2) * sin(dLon / 2) * sin(dLon / 2)
        let c = 2 * atan2(sqrt(a), sqrt(max(0, 1 - a)))
        return earthRadiusKm * c
    }

    /// Computes daily prayer times using Umm al-Qura parameters:
    /// Fajr -18.5°, Sunrise/Maghrib -0.833°, Asr Shafi'i/Hanbali shadow factor 1,
    /// Isha +90 minutes after Maghrib (+120 minutes during Ramadan).
    static func calculate(
        date: Date,
        latitude: Double,
        longitude: Double,
        timeZone: TimeZone = .current
    ) -> PrayerTimesResult {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone
        let components = cal.dateComponents([.year, .month, .day], from: date)
        let year = components.year ?? 2026
        let month = components.month ?? 1
        let day = components.day ?? 1

        let jd = julianDate(year: year, month: month, day: day)
        let tzOffsetHours = Double(timeZone.secondsFromGMT(for: date)) / 3600.0

        // Solar position at local noon estimate
        let d = jd - 2451545.0
        let g = normalizeDegrees(357.529 + 0.98560028 * d)
        let q = normalizeDegrees(280.459 + 0.98564736 * d)
        let l = normalizeDegrees(q + 1.915 * sin(degreesToRadians(g)) + 0.020 * sin(degreesToRadians(2 * g)))
        let e = 23.439 - 0.00000036 * d

        let ra = radiansToDegrees(atan2(cos(degreesToRadians(e)) * sin(degreesToRadians(l)), cos(degreesToRadians(l)))) / 15.0
        let raNormalized = normalizeHours(ra)
        let eqtHours = q / 15.0 - raNormalized
        let wrappedEqT: Double
        if eqtHours > 12 {
            wrappedEqT = eqtHours - 24
        } else if eqtHours < -12 {
            wrappedEqT = eqtHours + 24
        } else {
            wrappedEqT = eqtHours
        }

        let declinationRad = asin(sin(degreesToRadians(e)) * sin(degreesToRadians(l)))
        let latRad = degreesToRadians(latitude)

        let solarNoonHours = 12.0 + tzOffsetHours - (longitude / 15.0) - wrappedEqT

        let sunriseOffset = hourAngleHours(latitudeRad: latRad, declinationRad: declinationRad, altitudeDeg: -0.833) ?? 6.0
        let fajrOffset = hourAngleHours(latitudeRad: latRad, declinationRad: declinationRad, altitudeDeg: -18.5) ?? 7.5
        let asrAltitudeDeg = radiansToDegrees(atan(1.0 / (1.0 + tan(abs(latRad - declinationRad)))))
        let asrOffset = hourAngleHours(latitudeRad: latRad, declinationRad: declinationRad, altitudeDeg: asrAltitudeDeg) ?? 3.5

        let startOfDay = cal.startOfDay(for: date)
        let fajr = startOfDay.addingTimeInterval((solarNoonHours - fajrOffset) * 3600.0)
        let sunrise = startOfDay.addingTimeInterval((solarNoonHours - sunriseOffset) * 3600.0)
        let dhuhr = startOfDay.addingTimeInterval(solarNoonHours * 3600.0)
        let asr = startOfDay.addingTimeInterval((solarNoonHours + asrOffset) * 3600.0)
        let maghrib = startOfDay.addingTimeInterval((solarNoonHours + sunriseOffset) * 3600.0)

        let ishaMinutes = HijriDateHelper.isRamadan(for: date) ? 120.0 : 90.0
        let isha = maghrib.addingTimeInterval(ishaMinutes * 60.0)

        return PrayerTimesResult(
            fajr: fajr,
            sunrise: sunrise,
            dhuhr: dhuhr,
            asr: asr,
            maghrib: maghrib,
            isha: isha
        )
    }

    private static func hourAngleHours(latitudeRad: Double, declinationRad: Double, altitudeDeg: Double) -> Double? {
        let altRad = degreesToRadians(altitudeDeg)
        let numerator = sin(altRad) - sin(latitudeRad) * sin(declinationRad)
        let denominator = cos(latitudeRad) * cos(declinationRad)
        guard abs(denominator) > 1e-6 else { return nil }
        let cosH = numerator / denominator
        guard cosH >= -1.0 && cosH <= 1.0 else { return nil }
        return radiansToDegrees(acos(cosH)) / 15.0
    }

    private static func julianDate(year: Int, month: Int, day: Int) -> Double {
        var y = year
        var m = month
        if m <= 2 {
            y -= 1
            m += 12
        }
        let a = Int(Double(y) / 100.0)
        let b = 2 - a + Int(Double(a) / 4.0)
        return floor(365.25 * Double(y + 4716)) + floor(30.6001 * Double(m + 1)) + Double(day) + Double(b) - 1524.5
    }

    private static func degreesToRadians(_ deg: Double) -> Double { deg * .pi / 180.0 }
    private static func radiansToDegrees(_ rad: Double) -> Double { rad * 180.0 / .pi }

    private static func normalizeDegrees(_ value: Double) -> Double {
        var result = value.truncatingRemainder(dividingBy: 360.0)
        if result < 0 { result += 360.0 }
        return result
    }

    private static func normalizeHours(_ value: Double) -> Double {
        var result = value.truncatingRemainder(dividingBy: 24.0)
        if result < 0 { result += 24.0 }
        return result
    }
}
