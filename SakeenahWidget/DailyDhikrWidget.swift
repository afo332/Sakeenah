import WidgetKit
import SwiftUI

struct DhikrTimelineEntry: TimelineEntry {
    let date: Date
    let sample: SharedDhikrSample
    let hijriDate: String
    let windowTitle: String
}

struct DailyDhikrProvider: TimelineProvider {
    func placeholder(in context: Context) -> DhikrTimelineEntry {
        DhikrTimelineEntry(
            date: Date(),
            sample: SharedDhikrSamples.all[0],
            hijriDate: HijriDateHelper.hijriString(),
            windowTitle: HijriDateHelper.currentWindow().recommendedTitle
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (DhikrTimelineEntry) -> Void) {
        completion(makeEntry(for: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<DhikrTimelineEntry>) -> Void) {
        let now = Date()
        let hourStart = Calendar.current.dateInterval(of: .hour, for: now)?.start ?? now
        var entries: [DhikrTimelineEntry] = []
        for hourOffset in 0..<12 {
            if let date = Calendar.current.date(byAdding: .hour, value: hourOffset, to: hourStart) {
                entries.append(makeEntry(for: date))
            }
        }
        let nextRefresh = Calendar.current.date(byAdding: .hour, value: 12, to: hourStart) ?? now.addingTimeInterval(43200)
        completion(Timeline(entries: entries, policy: .after(nextRefresh)))
    }

    private func makeEntry(for date: Date) -> DhikrTimelineEntry {
        DhikrTimelineEntry(
            date: date,
            sample: SharedDhikrSamples.sample(for: date),
            hijriDate: HijriDateHelper.hijriString(for: date),
            windowTitle: HijriDateHelper.currentWindow(for: date).recommendedTitle
        )
    }
}

struct DailyDhikrWidgetEntryView: View {
    var entry: DhikrTimelineEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch family {
        case .accessoryRectangular:
            VStack(alignment: .trailing, spacing: 2) {
                Text(entry.windowTitle)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.secondary)
                Text(entry.sample.text)
                    .font(.caption.weight(.medium))
                    .lineLimit(2)
                    .multilineTextAlignment(.trailing)
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
            .containerBackground(for: .widget) { Color.clear }

        case .systemSmall:
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: "sparkles")
                        .font(.caption2)
                        .foregroundStyle(Color(hex: "#E8CB88"))
                    Spacer()
                    Text("سكينة")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(Color(hex: "#E8CB88"))
                }

                Spacer(minLength: 0)

                Text(entry.sample.text)
                    .font(.system(size: 13, weight: .semibold, design: .serif))
                    .foregroundStyle(Color(hex: "#FAF6EE"))
                    .lineLimit(4)
                    .multilineTextAlignment(.leading)

                Spacer(minLength: 0)

                Text(entry.sample.source)
                    .font(.caption2)
                    .foregroundStyle(Color(hex: "#FAF6EE").opacity(0.7))
                    .lineLimit(1)
            }
            .environment(\.layoutDirection, .rightToLeft)
            .containerBackground(for: .widget) {
                SakeenahTheme.heroGradient
            }

        default:
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label(entry.windowTitle, systemImage: "moon.stars.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color(hex: "#E8CB88"))
                    Spacer()
                    Text(entry.hijriDate)
                        .font(.caption2)
                        .foregroundStyle(Color(hex: "#FAF6EE").opacity(0.78))
                }

                Spacer(minLength: 0)

                Text(entry.sample.text)
                    .font(.system(size: 18, weight: .medium, design: .serif))
                    .foregroundStyle(Color(hex: "#FAF6EE"))
                    .lineSpacing(6)
                    .lineLimit(3)
                    .multilineTextAlignment(.leading)

                Spacer(minLength: 0)

                HStack {
                    Text(entry.sample.label)
                        .font(.caption2)
                        .foregroundStyle(Color(hex: "#FAF6EE").opacity(0.72))
                    Spacer()
                    Text(entry.sample.source)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(Color(hex: "#E8CB88"))
                }
            }
            .environment(\.layoutDirection, .rightToLeft)
            .containerBackground(for: .widget) {
                SakeenahTheme.heroGradient
            }
        }
    }
}

struct DailyDhikrWidget: Widget {
    let kind: String = "DailyDhikrWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: DailyDhikrProvider()) { entry in
            DailyDhikrWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("ذِكر الساعة — سكينة")
        .description("يعرض ذكراً متجدداً كل ساعة مع التاريخ الهجري بتقويم أم القرى.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular])
    }
}
