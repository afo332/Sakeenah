import Foundation
import SwiftUI

struct DhikrCategoriesManifest: Codable {
    let version: String
    let categories: [DhikrCategoryMeta]
}

struct DhikrCategoryMeta: Identifiable, Codable, Hashable {
    let id: String
    let title: String
    let subtitle: String
    let icon: String
    let colorHex: String
    let recommendedWindow: String
    let fileName: String
}

struct DhikrCategory: Identifiable, Hashable {
    let meta: DhikrCategoryMeta
    let items: [DhikrItem]

    var id: String { meta.id }
    var title: String { meta.title }
    var subtitle: String { meta.subtitle }
    var icon: String { meta.icon }
    var color: Color { Color(hex: meta.colorHex) }
    var totalRepetitions: Int { items.reduce(0) { $0 + $1.count } }
}

struct DhikrItem: Identifiable, Codable, Hashable {
    let id: String
    let title: String
    let text: String
    let count: Int
    let virtue: String
    let source: String
    let referenceLabel: String
    let isQuran: Bool
}

struct CustomDhikr: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var title: String
    var text: String
    var count: Int
    var note: String
    var createdAt: Date = Date()

    func asDhikrItem() -> DhikrItem {
        DhikrItem(
            id: "custom_\(id.uuidString)",
            title: title,
            text: text,
            count: max(1, count),
            virtue: note.isEmpty ? "ذِكرٌ شخصي مضاف إلى قائمتك الخاصة." : note,
            source: "أذكاري الخاصة",
            referenceLabel: "ذكر خاص",
            isQuran: false
        )
    }
}

struct RoutineTask: Identifiable, Codable, Hashable {
    let id: String
    var title: String
    var subtitle: String
    var icon: String
    var isCompleted: Bool

    static let defaults: [RoutineTask] = [
        RoutineTask(id: "morning_adhkar", title: "أذكار الصباح", subtitle: "تحصين اليوم وبركته", icon: "sunrise.fill", isCompleted: false),
        RoutineTask(id: "quran_wird", title: "ورد القرآن الكريم", subtitle: "ولو صفحة واحدة يومياً", icon: "book.fill", isCompleted: false),
        RoutineTask(id: "duha_prayer", title: "صلاة الضحى", subtitle: "صدقة عن كل مفصل", icon: "sun.max.fill", isCompleted: false),
        RoutineTask(id: "evening_adhkar", title: "أذكار المساء", subtitle: "سكينة آخر النهار", icon: "sunset.fill", isCompleted: false),
        RoutineTask(id: "salawat", title: "الصلاة على النبي ﷺ", subtitle: "مئة مرة أو أكثر", icon: "sparkles", isCompleted: false),
        RoutineTask(id: "sleep_adhkar", title: "أذكار النوم والوتر", subtitle: "ختام اليوم بحفظ الله", icon: "moon.stars.fill", isCompleted: false)
    ]
}

struct TasbeehPreset: Identifiable, Hashable, Codable {
    let id: String
    let phrase: String
    let defaultTarget: Int
    let virtue: String

    static let defaults: [TasbeehPreset] = [
        TasbeehPreset(id: "subhan", phrase: "سُبْحَانَ اللَّهِ", defaultTarget: 33, virtue: "تغرس بها نخلة في الجنة وتُمحى الخطايا."),
        TasbeehPreset(id: "hamd", phrase: "الْحَمْدُ لِلَّهِ", defaultTarget: 33, virtue: "تملأ الميزان شكراً ورضا بنعم الله."),
        TasbeehPreset(id: "akbar", phrase: "اللَّهُ أَكْبَرُ", defaultTarget: 34, virtue: "تعظيم الله فوق كل همٍّ ومشغلة."),
        TasbeehPreset(id: "subhan_bihamdih", phrase: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ", defaultTarget: 100, virtue: "من قالها مائة مرة حُطّت خطاياه بإذن الله."),
        TasbeehPreset(id: "subhan_azim", phrase: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ", defaultTarget: 33, virtue: "كلمتان خفيفتان على اللسان ثقيلتان في الميزان."),
        TasbeehPreset(id: "tahlil", phrase: "لَا إِلَٰهَ إِلَّا اللَّهُ", defaultTarget: 100, virtue: "أفضل الذكر وأعظم كلمة في الوجود."),
        TasbeehPreset(id: "istighfar", phrase: "أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ", defaultTarget: 100, virtue: "مفتاح الفرج والرزق وسعة الصدر."),
        TasbeehPreset(id: "hawqala", phrase: "لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ", defaultTarget: 33, virtue: "كنزٌ من كنوز الجنة."),
        TasbeehPreset(id: "salawat", phrase: "اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ", defaultTarget: 100, virtue: "يكفيك الله بها همك ويغفر ذنبك.")
    ]
}

struct WeeklyStatPoint: Identifiable, Hashable {
    let id: String
    let dayLabel: String
    let count: Int
    let isToday: Bool
}

enum AppAppearanceMode: String, CaseIterable, Identifiable, Codable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var label: String {
        switch self {
        case .system: return "تلقائي"
        case .light: return "نهاري"
        case .dark: return "ليلي"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

enum AppTab: Int, CaseIterable, Identifiable {
    case home = 0
    case adhkar = 1
    case tasbeeh = 2
    case prayer = 3
    case settings = 4

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .home: return "اليوم"
        case .adhkar: return "الأذكار"
        case .tasbeeh: return "المسبحة"
        case .prayer: return "المواقيت"
        case .settings: return "الإعدادات"
        }
    }

    var icon: String {
        switch self {
        case .home: return "sun.horizon.fill"
        case .adhkar: return "book.closed.fill"
        case .tasbeeh: return "circle.circle.fill"
        case .prayer: return "safari.fill"
        case .settings: return "gearshape.fill"
        }
    }
}

struct ReminderSettings: Codable, Equatable {
    var morningEnabled: Bool = true
    var morningHour: Int = 6
    var morningMinute: Int = 30

    var eveningEnabled: Bool = true
    var eveningHour: Int = 16
    var eveningMinute: Int = 30

    var sleepEnabled: Bool = true
    var sleepHour: Int = 22
    var sleepMinute: Int = 30

    var duhaEnabled: Bool = false
    var fridayEnabled: Bool = true
    var periodicEnabled: Bool = true
}
