import Foundation

/// Curated offline directory of major Saudi, Gulf, Arab, and Islamic cities for instant fallback without GPS.
struct CityPreset: Identifiable, Hashable, Codable {
    let id: String
    let name: String
    let country: String
    let latitude: Double
    let longitude: Double
    let timeZoneIdentifier: String

    var timeZone: TimeZone {
        TimeZone(identifier: timeZoneIdentifier) ?? .current
    }
}

enum CityDirectory {
    static let defaultCity = all[0]

    static let all: [CityPreset] = [
        CityPreset(id: "riyadh", name: "الرياض", country: "السعودية", latitude: 24.7136, longitude: 46.6753, timeZoneIdentifier: "Asia/Riyadh"),
        CityPreset(id: "makkah", name: "مكة المكرمة", country: "السعودية", latitude: 21.3891, longitude: 39.8579, timeZoneIdentifier: "Asia/Riyadh"),
        CityPreset(id: "madinah", name: "المدينة المنورة", country: "السعودية", latitude: 24.5247, longitude: 39.5692, timeZoneIdentifier: "Asia/Riyadh"),
        CityPreset(id: "jeddah", name: "جدة", country: "السعودية", latitude: 21.4858, longitude: 39.1925, timeZoneIdentifier: "Asia/Riyadh"),
        CityPreset(id: "dammam", name: "الدمام", country: "السعودية", latitude: 26.4207, longitude: 50.0888, timeZoneIdentifier: "Asia/Riyadh"),
        CityPreset(id: "abha", name: "أبها", country: "السعودية", latitude: 18.2164, longitude: 42.5053, timeZoneIdentifier: "Asia/Riyadh"),
        CityPreset(id: "dubai", name: "دبي", country: "الإمارات", latitude: 25.2048, longitude: 55.2708, timeZoneIdentifier: "Asia/Dubai"),
        CityPreset(id: "kuwait", name: "الكويت", country: "الكويت", latitude: 29.3759, longitude: 47.9774, timeZoneIdentifier: "Asia/Kuwait"),
        CityPreset(id: "doha", name: "الدوحة", country: "قطر", latitude: 25.2854, longitude: 51.5310, timeZoneIdentifier: "Asia/Qatar"),
        CityPreset(id: "manama", name: "المنامة", country: "البحرين", latitude: 26.2285, longitude: 50.5860, timeZoneIdentifier: "Asia/Bahrain"),
        CityPreset(id: "muscat", name: "مسقط", country: "عُمان", latitude: 23.5880, longitude: 58.3829, timeZoneIdentifier: "Asia/Muscat"),
        CityPreset(id: "cairo", name: "القاهرة", country: "مصر", latitude: 30.0444, longitude: 31.2357, timeZoneIdentifier: "Africa/Cairo"),
        CityPreset(id: "amman", name: "عمّان", country: "الأردن", latitude: 31.9454, longitude: 35.9284, timeZoneIdentifier: "Asia/Amman"),
        CityPreset(id: "quds", name: "القدس", country: "فلسطين", latitude: 31.7683, longitude: 35.2137, timeZoneIdentifier: "Asia/Jerusalem"),
        CityPreset(id: "casablanca", name: "الدار البيضاء", country: "المغرب", latitude: 33.5731, longitude: -7.5898, timeZoneIdentifier: "Africa/Casablanca"),
        CityPreset(id: "istanbul", name: "إسطنبول", country: "تركيا", latitude: 41.0082, longitude: 28.9784, timeZoneIdentifier: "Europe/Istanbul")
    ]
}
