import Foundation

/// Helper utilities for Saudi Arabia's official Umm al-Qura Hijri calendar and daily time windows.
enum HijriDateHelper {
    static let hijriCalendar: Calendar = {
        var cal = Calendar(identifier: .islamicUmmAlQura)
        cal.locale = Locale(identifier: "ar_SA")
        return cal
    }()

    static let gregorianCalendar: Calendar = {
        var cal = Calendar(identifier: .gregorian)
        cal.locale = Locale(identifier: "ar_SA")
        return cal
    }()

    static func hijriString(for date: Date = Date()) -> String {
        let formatter = DateFormatter()
        formatter.calendar = hijriCalendar
        formatter.locale = Locale(identifier: "ar_SA")
        formatter.dateFormat = "d MMMM yyyy هـ"
        return formatter.string(from: date)
    }

    static func gregorianString(for date: Date = Date()) -> String {
        let formatter = DateFormatter()
        formatter.calendar = gregorianCalendar
        formatter.locale = Locale(identifier: "ar_SA")
        formatter.dateFormat = "EEEE، d MMMM yyyy"
        return formatter.string(from: date)
    }

    static func dayKey(for date: Date = Date()) -> String {
        let comps = gregorianCalendar.dateComponents([.year, .month, .day], from: date)
        let y = comps.year ?? 2026
        let m = comps.month ?? 1
        let d = comps.day ?? 1
        return String(format: "%04d-%02d-%02d", y, m, d)
    }

    static func hijriMonth(for date: Date = Date()) -> Int {
        hijriCalendar.component(.month, from: date)
    }

    static func isRamadan(for date: Date = Date()) -> Bool {
        hijriMonth(for: date) == 9
    }

    static func isFriday(for date: Date = Date()) -> Bool {
        gregorianCalendar.component(.weekday, from: date) == 6
    }

    enum DailyWindow {
        case morning
        case midday
        case evening
        case night

        var greeting: String {
            switch self {
            case .morning: return "صباحُ الخير والطمأنينة"
            case .midday: return "طاب يومُك بذكر الله"
            case .evening: return "مساءُ السكينة والرضا"
            case .night: return "ليلةٌ هانئة في حفظ الله"
            }
        }

        var recommendedCategoryID: String {
            switch self {
            case .morning, .midday: return "morning"
            case .evening: return "evening"
            case .night: return "sleep"
            }
        }

        var recommendedTitle: String {
            switch self {
            case .morning, .midday: return "أذكار الصباح"
            case .evening: return "أذكار المساء"
            case .night: return "أذكار النوم"
            }
        }

        var recommendedSubtitle: String {
            switch self {
            case .morning: return "استفتح نهارك بالتحصين والذكر"
            case .midday: return "لا تنسَ ورد الصباح وصلاة الضحى"
            case .evening: return "حان وقت أذكار المساء بإذن الله"
            case .night: return "اختم يومك بسكينة وطمأنينة"
            }
        }

        var iconName: String {
            switch self {
            case .morning: return "sunrise.fill"
            case .midday: return "sun.max.fill"
            case .evening: return "sunset.fill"
            case .night: return "moon.stars.fill"
            }
        }
    }

    static func currentWindow(for date: Date = Date()) -> DailyWindow {
        let hour = gregorianCalendar.component(.hour, from: date)
        switch hour {
        case 4..<11: return .morning
        case 11..<15: return .midday
        case 15..<20: return .evening
        default: return .night
        }
    }
}
