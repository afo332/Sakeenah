import XCTest
@testable import Sakeenah

final class SakeenahTests: XCTestCase {
    func testArabicDiacriticStripping() {
        let vocalized = "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ"
        let stripped = ArabicTextHelper.stripTashkeel(vocalized)
        XCTAssertEqual(stripped, "سبحان الله وبحمده")
    }

    func testArabicSearchNormalization() {
        XCTAssertEqual(ArabicTextHelper.normalizeForSearch("أَذْكَارُ الصَّبَاحِ"), "اذكار الصباح")
        XCTAssertEqual(ArabicTextHelper.normalizeForSearch("إِلَى"), "الي")
        XCTAssertEqual(ArabicTextHelper.normalizeForSearch("سَكِينَةٌ"), "سكينه")
    }

    func testQiblaBearingRiyadhAndCairo() {
        // Riyadh (24.7136 N, 46.6753 E) -> Makkah (21.4225 N, 39.8262 E) ~ 244° (WSW)
        let riyadhBearing = PrayerTimeCalculator.qiblaBearing(latitude: 24.7136, longitude: 46.6753)
        XCTAssertGreaterThan(riyadhBearing, 238)
        XCTAssertLessThan(riyadhBearing, 250)

        // Cairo (30.0444 N, 31.2357 E) -> Makkah ~ 136° (SE)
        let cairoBearing = PrayerTimeCalculator.qiblaBearing(latitude: 30.0444, longitude: 31.2357)
        XCTAssertGreaterThan(cairoBearing, 130)
        XCTAssertLessThan(cairoBearing, 142)

        // Distance Riyadh -> Makkah ~ 780-810 km
        let dist = PrayerTimeCalculator.distanceToMakkahKm(latitude: 24.7136, longitude: 46.6753)
        XCTAssertGreaterThan(dist, 750)
        XCTAssertLessThan(dist, 830)
    }

    func testUmmAlQuraPrayerTimeOrderingAndIshaOffset() {
        let tz = TimeZone(identifier: "Asia/Riyadh")!
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = tz
        let date = cal.date(from: DateComponents(year: 2026, month: 12, day: 26, hour: 12))!

        let times = PrayerTimeCalculator.calculate(
            date: date,
            latitude: 24.7136,
            longitude: 46.6753,
            timeZone: tz
        )

        XCTAssertLessThan(times.fajr, times.sunrise)
        XCTAssertLessThan(times.sunrise, times.dhuhr)
        XCTAssertLessThan(times.dhuhr, times.asr)
        XCTAssertLessThan(times.asr, times.maghrib)
        XCTAssertLessThan(times.maghrib, times.isha)

        let expectedOffset: TimeInterval = HijriDateHelper.isRamadan(for: date) ? 7200 : 5400
        XCTAssertEqual(times.isha.timeIntervalSince(times.maghrib), expectedOffset, accuracy: 1.0)
    }

    @MainActor
    func testStoreLoadsAllCategoriesAndNames() {
        let store = DhikrStore(bundle: Bundle(for: SakeenahAppDummy.self))
        // Fallback to main bundle if test host hosts the app
        let mainStore = store.categories.isEmpty ? DhikrStore(bundle: .main) : store
        XCTAssertEqual(mainStore.categories.count, 9, "Expected 9 built-in Adhkar categories")
        XCTAssertEqual(mainStore.namesOfAllah.count, 99, "Expected exactly 99 Names of Allah")
        XCTAssertFalse(mainStore.allBuiltInItems.isEmpty)
    }

    func testSharedWidgetSamplesNonEmpty() {
        XCTAssertGreaterThanOrEqual(SharedDhikrSamples.all.count, 10)
        let sample = SharedDhikrSamples.sample(for: Date())
        XCTAssertFalse(sample.text.isEmpty)
    }
}

private final class SakeenahAppDummy {}
