import Foundation
import SwiftUI

/// Central offline state store persisting progress, streaks, favorites, custom adhkar, routine, and preferences.
@MainActor
final class DhikrStore: ObservableObject {
    // MARK: - Loaded Content
    @Published private(set) var categories: [DhikrCategory] = []
    @Published private(set) var namesOfAllah: [NameOfAllah] = []

    // MARK: - Navigation & Preferences
    @Published var selectedTab: AppTab = .home
    @Published var appearanceMode: AppAppearanceMode = .system { didSet { savePreferences() } }
    @Published var fontSize: Double = 22 { didSet { savePreferences() } }
    @Published var showTashkeel: Bool = true { didSet { savePreferences() } }
    @Published var hapticsEnabled: Bool = true { didSet { savePreferences() } }
    @Published var soundEnabled: Bool = false { didSet { savePreferences() } }
    @Published var autoAdvance: Bool = true { didSet { savePreferences() } }
    @Published var selectedCityID: String = CityDirectory.defaultCity.id { didSet { savePreferences() } }
    @Published var reminderSettings: ReminderSettings = ReminderSettings() { didSet { savePreferences() } }

    // MARK: - Daily Progress & Streaks
    @Published private(set) var currentDayKey: String = HijriDateHelper.dayKey()
    @Published private(set) var todayItemProgress: [String: Int] = [:]
    @Published private(set) var completedCategoryIDs: Set<String> = []
    @Published private(set) var currentStreak: Int = 0
    @Published private(set) var lastActiveDayKey: String = ""
    @Published private(set) var totalLifetimeCount: Int = 0
    @Published private(set) var weeklyHistory: [String: Int] = [:]

    // MARK: - User Collections
    @Published private(set) var favoriteIDs: Set<String> = []
    @Published var customAdhkar: [CustomDhikr] = [] { didSet { saveCollections() } }
    @Published var routineTasks: [RoutineTask] = RoutineTask.defaults { didSet { saveState() } }

    // MARK: - Tasbeeh State
    @Published var tasbeehPresetID: String = TasbeehPreset.defaults[0].id { didSet { saveState() } }
    @Published var customTasbeehPhrase: String = "" { didSet { saveState() } }
    @Published var tasbeehCount: Int = 0 { didSet { saveState() } }
    @Published var tasbeehTarget: Int = 33 { didSet { saveState() } }
    @Published var tasbeehTodayCount: Int = 0 { didSet { saveState() } }
    @Published var isFatimahMode: Bool = false { didSet { saveState() } }
    @Published var fatimahStage: Int = 0 { didSet { saveState() } }

    private let defaults = UserDefaults.standard
    private var isBootstrapping = true

    static let fatimahStages: [(phrase: String, target: Int, label: String)] = [
        ("سُبْحَانَ اللَّهِ", 33, "التسبيح"),
        ("الْحَمْدُ لِلَّهِ", 33, "التحميد"),
        ("اللَّهُ أَكْبَرُ", 34, "التكبير")
    ]

    init(bundle: Bundle = .main) {
        loadContent(from: bundle)
        loadPersistedData()
        refreshDayIfNeeded()
        isBootstrapping = false
    }

    // MARK: - Computed Properties
    var selectedCity: CityPreset {
        CityDirectory.all.first(where: { $0.id == selectedCityID }) ?? CityDirectory.defaultCity
    }

    var allBuiltInItems: [DhikrItem] {
        categories.flatMap { $0.items }
    }

    var allItemsIncludingCustom: [DhikrItem] {
        allBuiltInItems + customAdhkar.map { $0.asDhikrItem() }
    }

    var favoriteItems: [DhikrItem] {
        allItemsIncludingCustom.filter { favoriteIDs.contains($0.id) }
    }

    var activeTasbeehPreset: TasbeehPreset {
        TasbeehPreset.defaults.first(where: { $0.id == tasbeehPresetID }) ?? TasbeehPreset.defaults[0]
    }

    var activeTasbeehPhrase: String {
        if isFatimahMode {
            let safeIndex = min(max(0, fatimahStage), Self.fatimahStages.count - 1)
            return Self.fatimahStages[safeIndex].phrase
        }
        let trimmed = customTasbeehPhrase.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? activeTasbeehPreset.phrase : trimmed
    }

    var activeTasbeehTarget: Int {
        if isFatimahMode {
            let safeIndex = min(max(0, fatimahStage), Self.fatimahStages.count - 1)
            return Self.fatimahStages[safeIndex].target
        }
        return tasbeehTarget
    }

    /// Zero once a full day has been missed.
    var displayStreak: Int {
        let now = Date()
        let yesterday = HijriDateHelper.gregorianCalendar.date(byAdding: .day, value: -1, to: now) ?? now
        let active = [HijriDateHelper.dayKey(for: now), HijriDateHelper.dayKey(for: yesterday)]
        return active.contains(lastActiveDayKey) ? currentStreak : 0
    }

    var dailyRoutineProgress: Double {
        guard !routineTasks.isEmpty else { return 0 }
        let done = routineTasks.filter { $0.isCompleted }.count
        return Double(done) / Double(routineTasks.count)
    }

    var coreDailyGoalsProgress: Double {
        var achieved = 0.0
        if completedCategoryIDs.contains("morning") { achieved += 1 }
        if completedCategoryIDs.contains("evening") { achieved += 1 }
        if completedCategoryIDs.contains("sleep") { achieved += 1 }
        if tasbeehTodayCount >= 100 { achieved += 1 }
        return achieved / 4.0
    }

    var weeklyStats: [WeeklyStatPoint] {
        let cal = HijriDateHelper.gregorianCalendar
        let today = Date()
        let weekdayFormatter = DateFormatter()
        weekdayFormatter.calendar = cal
        weekdayFormatter.locale = Locale(identifier: "ar_SA")
        weekdayFormatter.dateFormat = "E"

        return (0..<7).reversed().compactMap { offset in
            guard let date = cal.date(byAdding: .day, value: -offset, to: today) else { return nil }
            let key = HijriDateHelper.dayKey(for: date)
            return WeeklyStatPoint(
                id: key,
                dayLabel: weekdayFormatter.string(from: date),
                count: weeklyHistory[key] ?? 0,
                isToday: offset == 0
            )
        }
    }

    // MARK: - Content Loading
    private func loadContent(from bundle: Bundle) {
        if let manifest: DhikrCategoriesManifest = decodeJSON(named: "categories", from: bundle) {
            categories = manifest.categories.compactMap { meta in
                guard let items: [DhikrItem] = decodeJSON(named: meta.fileName, from: bundle) else {
                    return nil
                }
                return DhikrCategory(meta: meta, items: items)
            }
        }
        if let names: [NameOfAllah] = decodeJSON(named: "asmaul_husna", from: bundle) {
            namesOfAllah = names
        }
    }

    private func decodeJSON<T: Decodable>(named name: String, from bundle: Bundle) -> T? {
        let url = bundle.url(forResource: name, withExtension: "json")
            ?? bundle.url(forResource: name, withExtension: "json", subdirectory: "Data")
        guard let url, let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    // MARK: - Day Rollover & Streaks
    func refreshDayIfNeeded(now: Date = Date()) {
        let today = HijriDateHelper.dayKey(for: now)
        guard today != currentDayKey else { return }
        currentDayKey = today
        todayItemProgress = [:]
        completedCategoryIDs = []
        tasbeehTodayCount = 0
        for index in routineTasks.indices {
            routineTasks[index].isCompleted = false
        }
        saveState()
    }

    private func registerActivity(increment: Int = 1) {
        refreshDayIfNeeded()
        totalLifetimeCount += increment
        weeklyHistory[currentDayKey, default: 0] += increment

        if lastActiveDayKey != currentDayKey {
            let cal = HijriDateHelper.gregorianCalendar
            if let yesterday = cal.date(byAdding: .day, value: -1, to: Date()),
               lastActiveDayKey == HijriDateHelper.dayKey(for: yesterday) {
                currentStreak += 1
            } else {
                currentStreak = 1
            }
            lastActiveDayKey = currentDayKey
        }
        saveState()
    }

    // MARK: - Adhkar Progress
    func completedCount(for item: DhikrItem) -> Int {
        todayItemProgress[item.id] ?? 0
    }

    func remainingCount(for item: DhikrItem) -> Int {
        max(0, item.count - completedCount(for: item))
    }

    func isCompleted(_ item: DhikrItem) -> Bool {
        completedCount(for: item) >= item.count
    }

    func categoryProgress(for category: DhikrCategory) -> Double {
        guard !category.items.isEmpty else { return 0 }
        let done = category.items.filter { isCompleted($0) }.count
        return Double(done) / Double(category.items.count)
    }

    @discardableResult
    func incrementDhikr(_ item: DhikrItem, in category: DhikrCategory?) -> Bool {
        refreshDayIfNeeded()
        let current = completedCount(for: item)
        guard current < item.count else { return true }
        let updated = current + 1
        todayItemProgress[item.id] = updated
        registerActivity(increment: 1)

        // يشمل العدّ من المفضلة أو البحث
        let owner = category ?? categories.first { $0.items.contains { $0.id == item.id } }
        if let category = owner {
            let allDone = category.items.allSatisfy { isCompleted($0) }
            if allDone {
                completedCategoryIDs.insert(category.id)
                syncRoutineCompletion(for: category.id)
            }
        }
        saveState()
        return updated >= item.count
    }

    func resetCategory(_ category: DhikrCategory) {
        for item in category.items {
            todayItemProgress.removeValue(forKey: item.id)
        }
        completedCategoryIDs.remove(category.id)
        saveState()
    }

    private func syncRoutineCompletion(for categoryID: String) {
        let mapping: [String: String] = [
            "morning": "morning_adhkar",
            "evening": "evening_adhkar",
            "sleep": "sleep_adhkar"
        ]
        guard let taskID = mapping[categoryID],
              let idx = routineTasks.firstIndex(where: { $0.id == taskID }) else { return }
        routineTasks[idx].isCompleted = true
    }

    // MARK: - Routine
    func toggleRoutineTask(id: String) {
        refreshDayIfNeeded()
        guard let idx = routineTasks.firstIndex(where: { $0.id == id }) else { return }
        routineTasks[idx].isCompleted.toggle()
        if routineTasks[idx].isCompleted {
            HapticsManager.success(enabled: hapticsEnabled)
        } else {
            HapticsManager.tap(enabled: hapticsEnabled)
        }
    }

    // MARK: - Favorites & Custom Adhkar
    func isFavorite(_ itemID: String) -> Bool {
        favoriteIDs.contains(itemID)
    }

    func toggleFavorite(_ itemID: String) {
        if favoriteIDs.contains(itemID) {
            favoriteIDs.remove(itemID)
        } else {
            favoriteIDs.insert(itemID)
            HapticsManager.tap(enabled: hapticsEnabled)
        }
        saveCollections()
    }

    func addCustomDhikr(title: String, text: String, count: Int, note: String) {
        let item = CustomDhikr(
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            text: text.trimmingCharacters(in: .whitespacesAndNewlines),
            count: max(1, count),
            note: note.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        customAdhkar.insert(item, at: 0)
    }

    func deleteCustomDhikr(id: UUID) {
        customAdhkar.removeAll { $0.id == id }
        favoriteIDs.remove("custom_\(id.uuidString)")
        saveCollections()
    }

    // MARK: - Tasbeeh Actions
    func incrementTasbeeh() -> (reachedTarget: Bool, finishedFatimah: Bool) {
        refreshDayIfNeeded()
        tasbeehCount += 1
        tasbeehTodayCount += 1
        registerActivity(increment: 1)

        let target = activeTasbeehTarget
        if isFatimahMode {
            if tasbeehCount >= target {
                if fatimahStage < Self.fatimahStages.count - 1 {
                    fatimahStage += 1
                    tasbeehCount = 0
                    HapticsManager.milestone(enabled: hapticsEnabled)
                    return (true, false)
                } else {
                    fatimahStage = 0
                    tasbeehCount = 0
                    HapticsManager.success(enabled: hapticsEnabled)
                    return (true, true)
                }
            }
            HapticsManager.tap(enabled: hapticsEnabled, soundEnabled: soundEnabled)
            return (false, false)
        } else {
            if target > 0 && tasbeehCount == target {
                HapticsManager.success(enabled: hapticsEnabled)
                return (true, false)
            }
            HapticsManager.tap(enabled: hapticsEnabled, soundEnabled: soundEnabled)
            return (false, false)
        }
    }

    func selectTasbeehPreset(_ preset: TasbeehPreset) {
        isFatimahMode = false
        customTasbeehPhrase = ""
        tasbeehPresetID = preset.id
        tasbeehTarget = preset.defaultTarget
        tasbeehCount = 0
    }

    func enableFatimahMode() {
        isFatimahMode = true
        fatimahStage = 0
        tasbeehCount = 0
    }

    func resetTasbeehCounter() {
        tasbeehCount = 0
        if isFatimahMode {
            fatimahStage = 0
        }
    }

    // MARK: - Display & Backup Helpers
    func formattedText(_ text: String) -> String {
        ArabicTextHelper.displayText(text, showTashkeel: showTashkeel)
    }

    func exportBackupJSON() -> String {
        struct BackupPayload: Codable {
            let exportedAt: String
            let currentStreak: Int
            let totalLifetimeCount: Int
            let favoriteIDs: [String]
            let customAdhkar: [CustomDhikr]
            let weeklyHistory: [String: Int]
        }
        let payload = BackupPayload(
            exportedAt: ISO8601DateFormatter().string(from: Date()),
            currentStreak: currentStreak,
            totalLifetimeCount: totalLifetimeCount,
            favoriteIDs: Array(favoriteIDs).sorted(),
            customAdhkar: customAdhkar,
            weeklyHistory: weeklyHistory
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(payload),
              let string = String(data: data, encoding: .utf8) else {
            return "{}"
        }
        return string
    }

    func resetAllProgress() {
        todayItemProgress = [:]
        completedCategoryIDs = []
        currentStreak = 0
        lastActiveDayKey = ""
        totalLifetimeCount = 0
        weeklyHistory = [:]
        tasbeehCount = 0
        tasbeehTodayCount = 0
        for idx in routineTasks.indices {
            routineTasks[idx].isCompleted = false
        }
        saveState()
    }

    // MARK: - Persistence
    private enum Keys {
        static let preferences = "sakeenah.preferences.v1"
        static let state = "sakeenah.state.v1"
        static let collections = "sakeenah.collections.v1"
    }

    private struct PreferencesBlob: Codable {
        var appearanceMode: AppAppearanceMode
        var fontSize: Double
        var showTashkeel: Bool
        var hapticsEnabled: Bool
        var soundEnabled: Bool
        var autoAdvance: Bool
        var selectedCityID: String
        var reminderSettings: ReminderSettings
    }

    private struct StateBlob: Codable {
        var currentDayKey: String
        var todayItemProgress: [String: Int]
        var completedCategoryIDs: [String]
        var currentStreak: Int
        var lastActiveDayKey: String
        var totalLifetimeCount: Int
        var weeklyHistory: [String: Int]
        var routineTasks: [RoutineTask]
        var tasbeehPresetID: String
        var customTasbeehPhrase: String
        var tasbeehCount: Int
        var tasbeehTarget: Int
        var tasbeehTodayCount: Int
        var isFatimahMode: Bool
        var fatimahStage: Int
    }

    private struct CollectionsBlob: Codable {
        var favoriteIDs: [String]
        var customAdhkar: [CustomDhikr]
    }

    private func savePreferences() {
        guard !isBootstrapping else { return }
        let blob = PreferencesBlob(
            appearanceMode: appearanceMode,
            fontSize: fontSize,
            showTashkeel: showTashkeel,
            hapticsEnabled: hapticsEnabled,
            soundEnabled: soundEnabled,
            autoAdvance: autoAdvance,
            selectedCityID: selectedCityID,
            reminderSettings: reminderSettings
        )
        if let data = try? JSONEncoder().encode(blob) {
            defaults.set(data, forKey: Keys.preferences)
        }
    }

    private func saveState() {
        guard !isBootstrapping else { return }
        let blob = StateBlob(
            currentDayKey: currentDayKey,
            todayItemProgress: todayItemProgress,
            completedCategoryIDs: Array(completedCategoryIDs),
            currentStreak: currentStreak,
            lastActiveDayKey: lastActiveDayKey,
            totalLifetimeCount: totalLifetimeCount,
            weeklyHistory: weeklyHistory,
            routineTasks: routineTasks,
            tasbeehPresetID: tasbeehPresetID,
            customTasbeehPhrase: customTasbeehPhrase,
            tasbeehCount: tasbeehCount,
            tasbeehTarget: tasbeehTarget,
            tasbeehTodayCount: tasbeehTodayCount,
            isFatimahMode: isFatimahMode,
            fatimahStage: fatimahStage
        )
        if let data = try? JSONEncoder().encode(blob) {
            defaults.set(data, forKey: Keys.state)
        }
    }

    private func saveCollections() {
        guard !isBootstrapping else { return }
        let blob = CollectionsBlob(
            favoriteIDs: Array(favoriteIDs),
            customAdhkar: customAdhkar
        )
        if let data = try? JSONEncoder().encode(blob) {
            defaults.set(data, forKey: Keys.collections)
        }
    }

    private func loadPersistedData() {
        if let data = defaults.data(forKey: Keys.preferences),
           let blob = try? JSONDecoder().decode(PreferencesBlob.self, from: data) {
            appearanceMode = blob.appearanceMode
            fontSize = blob.fontSize
            showTashkeel = blob.showTashkeel
            hapticsEnabled = blob.hapticsEnabled
            soundEnabled = blob.soundEnabled
            autoAdvance = blob.autoAdvance
            selectedCityID = blob.selectedCityID
            reminderSettings = blob.reminderSettings
        }
        if let data = defaults.data(forKey: Keys.state),
           let blob = try? JSONDecoder().decode(StateBlob.self, from: data) {
            currentDayKey = blob.currentDayKey
            todayItemProgress = blob.todayItemProgress
            completedCategoryIDs = Set(blob.completedCategoryIDs)
            currentStreak = blob.currentStreak
            lastActiveDayKey = blob.lastActiveDayKey
            totalLifetimeCount = blob.totalLifetimeCount
            weeklyHistory = blob.weeklyHistory
            routineTasks = blob.routineTasks.isEmpty ? RoutineTask.defaults : blob.routineTasks
            tasbeehPresetID = blob.tasbeehPresetID
            customTasbeehPhrase = blob.customTasbeehPhrase
            tasbeehCount = blob.tasbeehCount
            tasbeehTarget = blob.tasbeehTarget
            tasbeehTodayCount = blob.tasbeehTodayCount
            isFatimahMode = blob.isFatimahMode
            fatimahStage = blob.fatimahStage
        }
        if let data = defaults.data(forKey: Keys.collections),
           let blob = try? JSONDecoder().decode(CollectionsBlob.self, from: data) {
            favoriteIDs = Set(blob.favoriteIDs)
            customAdhkar = blob.customAdhkar
        }
    }
}
