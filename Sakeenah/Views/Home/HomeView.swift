import SwiftUI
import UIKit

struct HomeView: View {
    @EnvironmentObject private var store: DhikrStore
    @State private var selectedCategory: DhikrCategory?
    @State private var copiedSampleToast = false

    private var window: HijriDateHelper.DailyWindow {
        HijriDateHelper.currentWindow()
    }

    private var recommendedCategory: DhikrCategory? {
        store.categories.first(where: { $0.id == window.recommendedCategoryID })
    }

    private var fridayCategory: DhikrCategory? {
        store.categories.first(where: { $0.id == "friday" })
    }

    private var sampleDhikr: SharedDhikrSample {
        SharedDhikrSamples.sample()
    }

    private var quickCategories: [DhikrCategory] {
        let priority = ["morning", "evening", "after_prayer", "sleep", "wakeup", "supplications"]
        return priority.compactMap { id in store.categories.first(where: { $0.id == id }) }
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    headerBar
                    contextualHeroCard

                    if HijriDateHelper.isFriday(), let friday = fridayCategory {
                        fridayBanner(category: friday)
                    }

                    statsStrip
                    quickAccessGrid
                    dailyRoutineSection
                    featuredDhikrCard
                    asmaulHusnaEntryCard
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
            .background(SakeenahTheme.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(item: $selectedCategory) { category in
                AdhkarReaderView(category: category)
            }
            .overlay(alignment: .bottom) {
                if copiedSampleToast {
                    Text("تم نسخ الذكر")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .background(Capsule().fill(SakeenahTheme.emeraldDeep))
                        .padding(.bottom, 16)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
    }

    private var headerBar: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text(window.greeting)
                    .font(.title2.weight(.bold))
                    .foregroundStyle(SakeenahTheme.textPrimary)

                HStack(spacing: 8) {
                    Text(HijriDateHelper.hijriString())
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(SakeenahTheme.gold)

                    Text("•")
                        .foregroundStyle(SakeenahTheme.textMuted)

                    Text(HijriDateHelper.gregorianString())
                        .font(.caption)
                        .foregroundStyle(SakeenahTheme.textSecondary)
                }
            }

            Spacer()

            ZStack {
                Circle()
                    .fill(SakeenahTheme.emeraldSoft)
                    .frame(width: 44, height: 44)
                Image(systemName: window.iconName)
                    .font(.system(size: 19))
                    .foregroundStyle(SakeenahTheme.emerald)
            }
        }
        .padding(.top, 6)
    }

    private var contextualHeroCard: some View {
        Button {
            if let recommended = recommendedCategory {
                selectedCategory = recommended
            }
        } label: {
            ZStack {
                SakeenahTheme.heroGradient
                GeometricPatternView(tint: Color(hex: "#E4C580"), opacity: 0.13)

                HStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 8) {
                        Label(window.recommendedTitle, systemImage: window.iconName)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color(hex: "#E9CC89"))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(Color.white.opacity(0.11)))

                        Text(window.recommendedSubtitle)
                            .font(.headline.weight(.bold))
                            .foregroundStyle(Color(hex: "#FAF6EE"))
                            .multilineTextAlignment(.leading)

                        if let cat = recommendedCategory {
                            let doneCount = cat.items.filter { store.isCompleted($0) }.count
                            Text("\(doneCount) من \(cat.items.count) ذكر مكتمل اليوم")
                                .font(.caption)
                                .foregroundStyle(Color(hex: "#FAF6EE").opacity(0.75))
                        }

                        HStack(spacing: 6) {
                            Text("ابدأ الآن")
                                .font(.subheadline.weight(.semibold))
                            Image(systemName: "arrow.left")
                                .font(.caption.weight(.bold))
                        }
                        .foregroundStyle(Color(hex: "#123A2E"))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(Color(hex: "#E4C580")))
                        .padding(.top, 2)
                    }

                    Spacer(minLength: 8)

                    ZStack {
                        ProgressRingView(
                            progress: recommendedCategory.map { store.categoryProgress(for: $0) } ?? 0,
                            lineWidth: 7,
                            trackColor: Color.white.opacity(0.16),
                            progressColor: Color(hex: "#E4C580")
                        )
                        .frame(width: 78, height: 78)

                        let pct = Int(((recommendedCategory.map { store.categoryProgress(for: $0) } ?? 0) * 100).rounded())
                        Text("\(pct)%")
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .foregroundStyle(Color(hex: "#FAF6EE"))
                    }
                }
                .padding(20)
            }
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func fridayBanner(category: DhikrCategory) -> some View {
        Button {
            selectedCategory = category
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(SakeenahTheme.gold.opacity(0.18))
                        .frame(width: 42, height: 42)
                    Image(systemName: "sparkles")
                        .foregroundStyle(SakeenahTheme.gold)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("جمعة مباركة — سنن اليوم")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(SakeenahTheme.textPrimary)
                    Text("سورة الكهف • الصلاة على النبي ﷺ • ساعة الاستجابة")
                        .font(.caption)
                        .foregroundStyle(SakeenahTheme.textSecondary)
                }

                Spacer()

                Image(systemName: "chevron.left")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(SakeenahTheme.gold)
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(SakeenahTheme.goldSoft)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(SakeenahTheme.gold.opacity(0.35), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private var statsStrip: some View {
        HStack(spacing: 10) {
            statTile(
                title: "سلسلة الأيام",
                value: "\(store.displayStreak)",
                icon: "flame.fill",
                tint: SakeenahTheme.gold
            )
            statTile(
                title: "تسبيح اليوم",
                value: "\(store.tasbeehTodayCount)",
                icon: "circle.circle.fill",
                tint: SakeenahTheme.emerald
            )
            statTile(
                title: "إجمالي الذكر",
                value: "\(store.totalLifetimeCount)",
                icon: "heart.fill",
                tint: Color(hex: "#7A5448")
            )
        }
    }

    private func statTile(title: String, value: String, icon: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .font(.caption)
                    .foregroundStyle(tint)
                Spacer()
            }
            Text(value)
                .font(.system(.title3, design: .rounded).weight(.bold))
                .foregroundStyle(SakeenahTheme.textPrimary)
                .monospacedDigit()
            Text(title)
                .font(.caption2)
                .foregroundStyle(SakeenahTheme.textSecondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .sakeenahCard(padding: 12, cornerRadius: 16)
    }

    private var quickAccessGrid: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("الأذكار اليومية")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(SakeenahTheme.textPrimary)
                Spacer()
                Button("عرض الكل") {
                    store.selectedTab = .adhkar
                }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(SakeenahTheme.emerald)
            }

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(quickCategories) { category in
                    Button {
                        selectedCategory = category
                    } label: {
                        let progress = store.categoryProgress(for: category)
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                                        .fill(category.color.opacity(0.15))
                                        .frame(width: 36, height: 36)
                                    Image(systemName: category.icon)
                                        .font(.system(size: 16))
                                        .foregroundStyle(category.color)
                                }
                                Spacer()
                                if progress >= 1.0 {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(SakeenahTheme.success)
                                        .font(.subheadline)
                                } else {
                                    Text("\(category.items.count)")
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(SakeenahTheme.textMuted)
                                        .padding(.horizontal, 7)
                                        .padding(.vertical, 3)
                                        .background(Capsule().fill(SakeenahTheme.surfaceSecondary))
                                }
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                Text(category.title)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(SakeenahTheme.textPrimary)
                                    .lineLimit(1)
                                Text(category.subtitle)
                                    .font(.caption2)
                                    .foregroundStyle(SakeenahTheme.textSecondary)
                                    .lineLimit(1)
                            }

                            ProgressView(value: progress)
                                .tint(category.color)
                                .scaleEffect(y: 0.8)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .sakeenahCard(padding: 13, cornerRadius: 18)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var dailyRoutineSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("الورد اليومي")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(SakeenahTheme.textPrimary)
                Spacer()
                let done = store.routineTasks.filter(\.isCompleted).count
                Text("\(done) / \(store.routineTasks.count)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(SakeenahTheme.emerald)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(SakeenahTheme.emeraldSoft))
            }

            VStack(spacing: 0) {
                ForEach(Array(store.routineTasks.enumerated()), id: \.element.id) { index, task in
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                            store.toggleRoutineTask(id: task.id)
                        }
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                                .font(.title3)
                                .foregroundStyle(task.isCompleted ? SakeenahTheme.success : SakeenahTheme.textMuted)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(task.title)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(task.isCompleted ? SakeenahTheme.textMuted : SakeenahTheme.textPrimary)
                                    .strikethrough(task.isCompleted)
                                Text(task.subtitle)
                                    .font(.caption2)
                                    .foregroundStyle(SakeenahTheme.textSecondary)
                            }

                            Spacer()

                            Image(systemName: task.icon)
                                .font(.footnote)
                                .foregroundStyle(SakeenahTheme.gold.opacity(task.isCompleted ? 0.4 : 0.9))
                        }
                        .padding(.vertical, 11)
                        .padding(.horizontal, 4)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    if index < store.routineTasks.count - 1 {
                        Divider().overlay(SakeenahTheme.border.opacity(0.6))
                    }
                }
            }
            .sakeenahCard(padding: 14, cornerRadius: 20)
        }
    }

    private var featuredDhikrCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("ذِكر الساعة", systemImage: "quote.opening")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(SakeenahTheme.gold)
                Spacer()
                Button {
                    UIPasteboard.general.string = store.formattedText(sampleDhikr.text)
                    HapticsManager.tap(enabled: store.hapticsEnabled)
                    withAnimation { copiedSampleToast = true }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
                        withAnimation { copiedSampleToast = false }
                    }
                } label: {
                    Label("نسخ", systemImage: "doc.on.doc")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(SakeenahTheme.emerald)
                }
            }

            Text(store.formattedText(sampleDhikr.text))
                .font(.system(size: 19, weight: .medium, design: .serif))
                .foregroundStyle(SakeenahTheme.textPrimary)
                .lineSpacing(8)
                .frame(maxWidth: .infinity, alignment: .center)
                .multilineTextAlignment(.center)
                .padding(.vertical, 6)

            HStack {
                Text(sampleDhikr.label)
                    .font(.caption2)
                    .foregroundStyle(SakeenahTheme.textSecondary)
                Spacer()
                Text(sampleDhikr.source)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(SakeenahTheme.gold)
            }
        }
        .sakeenahCard(padding: 16, cornerRadius: 20)
    }

    private var asmaulHusnaEntryCard: some View {
        NavigationLink {
            AsmaulHusnaView()
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(SakeenahTheme.emeraldSoft)
                        .frame(width: 48, height: 48)
                    Text("٩٩")
                        .font(.system(.headline, design: .serif).weight(.bold))
                        .foregroundStyle(SakeenahTheme.emerald)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text("أسماء الله الحسنى")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(SakeenahTheme.textPrimary)
                    Text("تأمل الأسماء التسعة والتسعين ومعانيها الجليلة")
                        .font(.caption)
                        .foregroundStyle(SakeenahTheme.textSecondary)
                }

                Spacer()

                Image(systemName: "chevron.left")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(SakeenahTheme.textMuted)
            }
            .sakeenahCard(padding: 14, cornerRadius: 18)
        }
        .buttonStyle(.plain)
    }
}
