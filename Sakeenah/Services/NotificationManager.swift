import Foundation
import UserNotifications

/// Local offline reminder scheduler using UNUserNotificationCenter (no remote push server needed).
@MainActor
final class NotificationManager: ObservableObject {
    static let shared = NotificationManager()

    @Published private(set) var authorizationStatus: UNAuthorizationStatus = .notDetermined

    private let center = UNUserNotificationCenter.current()

    private init() {
        Task { await refreshAuthorizationStatus() }
    }

    func refreshAuthorizationStatus() async {
        let settings = await center.notificationSettings()
        authorizationStatus = settings.authorizationStatus
    }

    func requestPermission() async -> Bool {
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            await refreshAuthorizationStatus()
            return granted
        } catch {
            return false
        }
    }

    private var syncTask: Task<Void, Never>?

    /// Runs syncs one after another so the latest settings always win.
    func syncSchedules(with config: ReminderSettings) async {
        let previous = syncTask
        let task = Task {
            await previous?.value
            await performSync(with: config)
        }
        syncTask = task
        await task.value
    }

    private func performSync(with config: ReminderSettings) async {
        await refreshAuthorizationStatus()
        guard authorizationStatus == .authorized || authorizationStatus == .provisional else {
            return
        }

        center.removeAllPendingNotificationRequests()

        if config.morningEnabled {
            scheduleDaily(
                id: "sakeenah.morning",
                title: "أذكار الصباح",
                body: "أصبحنا وأصبح الملك لله — خذ دقائق تحصّن بها يومك بذكر الله.",
                hour: config.morningHour,
                minute: config.morningMinute
            )
        }

        if config.eveningEnabled {
            scheduleDaily(
                id: "sakeenah.evening",
                title: "أذكار المساء",
                body: "أمسينا وأمسى الملك لله — حان وقت السكينة وأذكار المساء.",
                hour: config.eveningHour,
                minute: config.eveningMinute
            )
        }

        if config.sleepEnabled {
            scheduleDaily(
                id: "sakeenah.sleep",
                title: "أذكار النوم",
                body: "باسمك ربي وضعت جنبي — اختم يومك بآية الكرسي والمعوذات.",
                hour: config.sleepHour,
                minute: config.sleepMinute
            )
        }

        if config.duhaEnabled {
            scheduleDaily(
                id: "sakeenah.duha",
                title: "صلاة الضحى",
                body: "لا تنسَ ركعتي الضحى؛ صدقةٌ عن كل مفصلٍ في جسدك.",
                hour: 9,
                minute: 30
            )
        }

        if config.fridayEnabled {
            var comps = DateComponents()
            comps.weekday = 6 // Friday
            comps.hour = 10
            comps.minute = 0
            let content = makeContent(
                title: "سنن يوم الجمعة",
                body: "نور ما بين الجمعتين بسورة الكهف، وأكثر من الصلاة على النبي ﷺ."
            )
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
            let request = UNNotificationRequest(identifier: "sakeenah.friday", content: content, trigger: trigger)
            try? await center.add(request)
        }

        if config.periodicEnabled {
            let reminders: [(Int, String)] = [
                (11, "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ"),
                (13, "أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ"),
                (15, "لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ"),
                (18, "اللَّهُمَّ صَلِّ وَسَلِّمْ وَبَارِكْ عَلَى نَبِيِّنَا مُحَمَّدٍ"),
                (20, "الْحَمْدُ لِلَّهِ حَمْدًا كَثِيرًا طَيِّبًا مُبَارَكًا فِيهِ")
            ]
            for (hour, phrase) in reminders {
                scheduleDaily(
                    id: "sakeenah.periodic.\(hour)",
                    title: "رطّب لسانك بذكر الله",
                    body: phrase,
                    hour: hour,
                    minute: 0
                )
            }
        }
    }

    private func scheduleDaily(id: String, title: String, body: String, hour: Int, minute: Int) {
        var comps = DateComponents()
        comps.hour = hour
        comps.minute = minute
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        let request = UNNotificationRequest(identifier: id, content: makeContent(title: title, body: body), trigger: trigger)
        center.add(request)
    }

    private func makeContent(title: String, body: String) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        return content
    }
}
