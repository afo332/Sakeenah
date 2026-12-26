import SwiftUI
import Charts

struct TasbeehView: View {
    @EnvironmentObject private var store: DhikrStore
    @State private var showResetAlert = false
    @State private var showCustomPhraseSheet = false
    @State private var tempPhrase = ""
    @State private var pulseScale: CGFloat = 1.0
    @State private var completionBanner: String?

    private let targetOptions = [33, 99, 100, 1000, 0]

    private var ringProgress: Double {
        let target = store.activeTasbeehTarget
        guard target > 0 else {
            return Double(store.tasbeehCount % 33) / 33.0
        }
        return min(1.0, Double(store.tasbeehCount) / Double(target))
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    presetSelectorRow

                    if store.isFatimahMode {
                        fatimahStageIndicator
                    }

                    phraseCard
                    tactileCounterRing
                    targetSelectorBar
                    weeklyChartCard
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
            .background(SakeenahTheme.background.ignoresSafeArea())
            .navigationTitle("المسبحة الإلكترونية")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showResetAlert = true
                    } label: {
                        Image(systemName: "arrow.counterclockwise")
                            .foregroundStyle(SakeenahTheme.emerald)
                    }
                    .accessibilityLabel("تصفير العداد")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        tempPhrase = store.customTasbeehPhrase
                        showCustomPhraseSheet = true
                    } label: {
                        Image(systemName: "square.and.pencil")
                            .foregroundStyle(SakeenahTheme.emerald)
                    }
                    .accessibilityLabel("ذكر مخصص")
                }
            }
            .alert("تصفير العداد الحالي؟", isPresented: $showResetAlert) {
                Button("إلغاء", role: .cancel) {}
                Button("تصفير", role: .destructive) {
                    withAnimation { store.resetTasbeehCounter() }
                }
            } message: {
                Text("سيُعاد عداد الدورة الحالية إلى الصفر مع الاحتفاظ بإحصائيات اليوم والإجمالي.")
            }
            .sheet(isPresented: $showCustomPhraseSheet) {
                customPhraseSheet
            }
            .overlay(alignment: .top) {
                if let banner = completionBanner {
                    Text(banner)
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .background(Capsule().fill(SakeenahTheme.success))
                        .padding(.top, 10)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
        }
    }

    private var presetSelectorRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Button {
                    withAnimation { store.enableFatimahMode() }
                } label: {
                    Label("تسبيح الزهراء (٣٣-٣٣-٣٤)", systemImage: "sparkles")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(store.isFatimahMode ? .white : SakeenahTheme.gold)
                        .padding(.horizontal, 13)
                        .padding(.vertical, 8)
                        .background(
                            Capsule().fill(store.isFatimahMode ? SakeenahTheme.gold : SakeenahTheme.goldSoft)
                        )
                }
                .buttonStyle(.plain)

                ForEach(TasbeehPreset.defaults) { preset in
                    let isSelected = !store.isFatimahMode && store.customTasbeehPhrase.isEmpty && store.tasbeehPresetID == preset.id
                    Button {
                        withAnimation { store.selectTasbeehPreset(preset) }
                    } label: {
                        Text(store.formattedText(preset.phrase))
                            .font(.caption.weight(.semibold))
                            .lineLimit(1)
                            .foregroundStyle(isSelected ? .white : SakeenahTheme.textPrimary)
                            .padding(.horizontal, 13)
                            .padding(.vertical, 8)
                            .background(
                                Capsule().fill(isSelected ? SakeenahTheme.emerald : SakeenahTheme.surface)
                            )
                            .overlay(
                                Capsule().strokeBorder(isSelected ? Color.clear : SakeenahTheme.border, lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 2)
        }
    }

    private var fatimahStageIndicator: some View {
        HStack(spacing: 6) {
            ForEach(Array(DhikrStore.fatimahStages.enumerated()), id: \.offset) { idx, stage in
                let isCurrent = idx == store.fatimahStage
                let isPassed = idx < store.fatimahStage
                VStack(spacing: 4) {
                    Text(stage.label)
                        .font(.caption2.weight(isCurrent ? .bold : .medium))
                        .foregroundStyle(isCurrent ? SakeenahTheme.emerald : (isPassed ? SakeenahTheme.success : SakeenahTheme.textMuted))
                    Capsule()
                        .fill(isCurrent ? SakeenahTheme.emerald : (isPassed ? SakeenahTheme.success : SakeenahTheme.border))
                        .frame(height: 4)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    private var phraseCard: some View {
        VStack(spacing: 8) {
            Text(store.formattedText(store.activeTasbeehPhrase))
                .font(.system(size: min(store.fontSize + 2, 28), weight: .semibold, design: .serif))
                .foregroundStyle(SakeenahTheme.textPrimary)
                .multilineTextAlignment(.center)
                .lineSpacing(8)

            if !store.isFatimahMode && store.customTasbeehPhrase.isEmpty {
                Text(store.activeTasbeehPreset.virtue)
                    .font(.caption)
                    .foregroundStyle(SakeenahTheme.textSecondary)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .sakeenahCard(padding: 18, cornerRadius: 22)
    }

    private var tactileCounterRing: some View {
        VStack(spacing: 14) {
            Button {
                performTap()
            } label: {
                ZStack {
                    Circle()
                        .fill(SakeenahTheme.surface)
                        .frame(width: 238, height: 238)
                        .shadow(color: SakeenahTheme.emerald.opacity(0.12), radius: 22, x: 0, y: 10)

                    ProgressRingView(
                        progress: ringProgress,
                        lineWidth: 14,
                        trackColor: SakeenahTheme.emeraldSoft,
                        progressColor: store.isFatimahMode ? SakeenahTheme.gold : SakeenahTheme.emerald
                    )
                    .frame(width: 214, height: 214)

                    VStack(spacing: 6) {
                        Text("\(store.tasbeehCount)")
                            .font(.system(size: 62, weight: .bold, design: .rounded))
                            .foregroundStyle(SakeenahTheme.textPrimary)
                            .monospacedDigit()
                            .contentTransition(.numericText())

                        Text(store.activeTasbeehTarget > 0 ? "الهدف: \(store.activeTasbeehTarget)" : "عدّ مفتوح")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(SakeenahTheme.gold)

                        Text("اضغط للتسبيح")
                            .font(.caption2)
                            .foregroundStyle(SakeenahTheme.textMuted)
                            .padding(.top, 2)
                    }
                }
                .scaleEffect(pulseScale)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("زر التسبيح، العدد الحالي \(store.tasbeehCount)")

            HStack(spacing: 24) {
                VStack(spacing: 2) {
                    Text("\(store.tasbeehTodayCount)")
                        .font(.headline.weight(.bold))
                        .foregroundStyle(SakeenahTheme.emerald)
                        .monospacedDigit()
                    Text("اليوم")
                        .font(.caption2)
                        .foregroundStyle(SakeenahTheme.textSecondary)
                }

                Divider().frame(height: 28)

                VStack(spacing: 2) {
                    Text("\(store.totalLifetimeCount)")
                        .font(.headline.weight(.bold))
                        .foregroundStyle(SakeenahTheme.textPrimary)
                        .monospacedDigit()
                    Text("الإجمالي")
                        .font(.caption2)
                        .foregroundStyle(SakeenahTheme.textSecondary)
                }
            }
        }
        .padding(.vertical, 6)
    }

    private var targetSelectorBar: some View {
        Group {
            if !store.isFatimahMode {
                HStack(spacing: 8) {
                    Text("الهدف:")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(SakeenahTheme.textSecondary)

                    ForEach(targetOptions, id: \.self) { value in
                        let selected = store.tasbeehTarget == value
                        Button {
                            withAnimation {
                                store.tasbeehTarget = value
                                store.tasbeehCount = 0
                            }
                        } label: {
                            Text(value == 0 ? "مفتوح" : "\(value)")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(selected ? .white : SakeenahTheme.textPrimary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(
                                    Capsule().fill(selected ? SakeenahTheme.emerald : SakeenahTheme.surfaceSecondary)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    private var weeklyChartCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("إحصائيات الأسبوع", systemImage: "chart.bar.fill")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(SakeenahTheme.textPrimary)
                Spacer()
                let sum = store.weeklyStats.reduce(0) { $0 + $1.count }
                Text("مجموع: \(sum)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(SakeenahTheme.gold)
                    .monospacedDigit()
            }

            Chart(store.weeklyStats) { point in
                BarMark(
                    x: .value("اليوم", point.dayLabel),
                    y: .value("التسبيح", point.count)
                )
                .foregroundStyle(point.isToday ? SakeenahTheme.emerald : SakeenahTheme.emerald.opacity(0.45))
                .cornerRadius(6)
            }
            .chartYAxis {
                AxisMarks(position: .leading)
            }
            .frame(height: 165)
        }
        .sakeenahCard(padding: 16, cornerRadius: 20)
    }

    private var customPhraseSheet: some View {
        NavigationStack {
            Form {
                Section("عبارة التسبيح الخاصة") {
                    TextField("اكتب الذكر الذي تود تكراره...", text: $tempPhrase)
                }
            }
            .scrollContentBackground(.hidden)
            .background(SakeenahTheme.background.ignoresSafeArea())
            .navigationTitle("تخصيص الذكر")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("إلغاء") { showCustomPhraseSheet = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("اعتماد") {
                        store.isFatimahMode = false
                        store.customTasbeehPhrase = tempPhrase.trimmingCharacters(in: .whitespacesAndNewlines)
                        store.tasbeehCount = 0
                        showCustomPhraseSheet = false
                    }
                }
            }
        }
        .presentationDetents([.height(220)])
        .environment(\.layoutDirection, .rightToLeft)
    }

    private func performTap() {
        withAnimation(.easeOut(duration: 0.08)) {
            pulseScale = 0.96
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.09) {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.6)) {
                pulseScale = 1.0
            }
        }

        let outcome = store.incrementTasbeeh()
        if outcome.finishedFatimah {
            showBanner("أتممت تسبيح المائة — تقبّل الله منك")
        } else if outcome.reachedTarget && !store.isFatimahMode {
            showBanner("أتممت هدفك (\(store.activeTasbeehTarget)) — بارك الله فيك")
        }
    }

    private func showBanner(_ text: String) {
        withAnimation { completionBanner = text }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
            withAnimation { completionBanner = nil }
        }
    }
}
