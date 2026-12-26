import Foundation

/// Lightweight curated Dhikr samples shared with WidgetKit so the widget needs no paid App Group entitlement.
struct SharedDhikrSample: Identifiable, Hashable {
    let id: Int
    let text: String
    let label: String
    let source: String
}

enum SharedDhikrSamples {
    static let all: [SharedDhikrSample] = [
        SharedDhikrSample(id: 0, text: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ", label: "خفيفتان على اللسان", source: "متفق عليه"),
        SharedDhikrSample(id: 1, text: "لَا إِلَٰهَ إِلَّا أَنْتَ سُبْحَانَكَ إِنِّي كُنْتُ مِنَ الظَّالِمِينَ", label: "دعوة ذي النون", source: "الأنبياء: 87"),
        SharedDhikrSample(id: 2, text: "يَا حَيُّ يَا قَيُّومُ بِرَحْمَتِكَ أَسْتَغِيثُ، أَصْلِحْ لِي شَأْنِي كُلَّهُ", label: "تفويض وتوكّل", source: "النسائي"),
        SharedDhikrSample(id: 3, text: "لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ", label: "كنز من كنوز الجنة", source: "متفق عليه"),
        SharedDhikrSample(id: 4, text: "اللَّهُمَّ صَلِّ وَسَلِّمْ وَبَارِكْ عَلَى نَبِيِّنَا مُحَمَّدٍ", label: "الصلاة على النبي ﷺ", source: "صحيح مسلم"),
        SharedDhikrSample(id: 5, text: "أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ وَأَتُوبُ إِلَيْهِ", label: "استغفار وتوبة", source: "صحيح البخاري"),
        SharedDhikrSample(id: 6, text: "رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ", label: "أجمع دعاء", source: "البقرة: 201"),
        SharedDhikrSample(id: 7, text: "حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ", label: "سكينة وطمأنينة", source: "آل عمران: 173"),
        SharedDhikrSample(id: 8, text: "اللَّهُمَّ إِنِّي أَسْأَلُكَ الْهُدَى وَالتُّقَى وَالْعَفَافَ وَالْغِنَى", label: "جوامع الدعاء", source: "صحيح مسلم"),
        SharedDhikrSample(id: 9, text: "يَا مُقَلِّبَ الْقُلُوبِ ثَبِّتْ قَلْبِي عَلَى دِينِكَ", label: "ثبات القلب", source: "الترمذي"),
        SharedDhikrSample(id: 10, text: "اللَّهُمَّ أَعِنِّي عَلَى ذِكْرِكَ وَشُكْرِكَ وَحُسْنِ عِبَادَتِكَ", label: "وصية نبوية", source: "أبو داود"),
        SharedDhikrSample(id: 11, text: "الْحَمْدُ لِلَّهِ حَمْدًا كَثِيرًا طَيِّبًا مُبَارَكًا فِيهِ", label: "شكر وحمد", source: "صحيح البخاري")
    ]

    static func sample(for date: Date = Date()) -> SharedDhikrSample {
        let hourIndex = Int(date.timeIntervalSince1970 / 3600)
        return all[abs(hourIndex) % all.count]
    }
}
