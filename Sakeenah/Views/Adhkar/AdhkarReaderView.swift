import SwiftUI
import UIKit

struct AdhkarReaderView: View {
    @EnvironmentObject private var store: DhikrStore

    let category: DhikrCategory?
    let screenTitle: String
    let items: [DhikrItem]

    @State private var currentIndex: Int
    @State private var showVirtueSheet = false
    @State private var toastMessage: String?
    @State private var renderedShareImage: UIImage?
    @State private var showShareSheet = false

    init(category: DhikrCategory, initialIndex: Int = 0) {
        self.category = category
        self.screenTitle = category.title
        self.items = category.items
        _currentIndex = State(initialValue: min(max(0, initialIndex), max(0, category.items.count - 1)))
    }

    init(customTitle: String, standaloneItems: [DhikrItem], initialIndex: Int = 0) {
        self.category = nil
        self.screenTitle = customTitle
        self.items = standaloneItems
        _currentIndex = State(initialValue: min(max(0, initialIndex), max(0, standaloneItems.count - 1)))
    }

    private var currentItem: DhikrItem? {
        guard items.indices.contains(currentIndex) else { return nil }
        return items[currentIndex]
    }

    private var categoryCompletedAll: Bool {
        !items.isEmpty && items.allSatisfy { store.isCompleted($0) }
    }

    var body: some View {
        VStack(spacing: 12) {
            if items.isEmpty {
                ContentUnavailableView("لا توجد أذكار هنا", systemImage: "book")
            } else {
                topProgressBar

                TabView(selection: $currentIndex) {
                    ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                        ScrollView(showsIndicators: false) {
                            dhikrCard(item: item)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                        }
                        .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                if let item = currentItem {
                    readerBottomControls(item: item)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 12)
                }
            }
        }
        .background(SakeenahTheme.background.ignoresSafeArea())
        .navigationTitle(screenTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarLeading) {
                if let item = currentItem {
                    Button {
                        store.toggleFavorite(item.id)
                    } label: {
                        Image(systemName: store.isFavorite(item.id) ? "heart.fill" : "heart")
                            .foregroundStyle(store.isFavorite(item.id) ? SakeenahTheme.danger : SakeenahTheme.textSecondary)
                    }
                    .accessibilityLabel("المفضلة")

                    Menu {
                        Button {
                            UIPasteboard.general.string = "\(store.formattedText(item.text))\n\n— \(item.source)"
                            showToast("تم نسخ الذكر")
                        } label: {
                            Label("نسخ النص", systemImage: "doc.on.doc")
                        }

                        Button {
                            prepareAndShareImage(for: item)
                        } label: {
                            Label("مشاركة كبطاقة صورة", systemImage: "photo.on.rectangle")
                        }

                        if let category {
                            Divider()
                            Button(role: .destructive) {
                                store.resetCategory(category)
                                currentIndex = 0
                                showToast("تم تصفير القسم لليوم")
                            } label: {
                                Label("إعادة تعيين القسم", systemImage: "arrow.counterclockwise")
                            }
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .foregroundStyle(SakeenahTheme.emerald)
                    }
                }
            }
        }
        .sheet(isPresented: $showVirtueSheet) {
            if let item = currentItem {
                virtueSheet(item: item)
            }
        }
        .sheet(isPresented: $showShareSheet) {
            if let image = renderedShareImage {
                ActivityShareSheet(items: [image])
            }
        }
        .overlay(alignment: .top) {
            if let message = toastMessage {
                Text(message)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 10)
                    .background(Capsule().fill(SakeenahTheme.emeraldDeep))
                    .padding(.top, 10)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
    }

    private var topProgressBar: some View {
        VStack(spacing: 6) {
            HStack {
                Text("\(currentIndex + 1) من \(items.count)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(SakeenahTheme.textSecondary)
                    .monospacedDigit()
                Spacer()
                if categoryCompletedAll {
                    Label("تقبّل الله منك", systemImage: "checkmark.seal.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(SakeenahTheme.success)
                }
            }
            ProgressView(value: Double(currentIndex + 1), total: Double(max(1, items.count)))
                .tint(SakeenahTheme.emerald)
        }
        .padding(.horizontal, 16)
        .padding(.top, 4)
    }

    private func dhikrCard(item: DhikrItem) -> some View {
        VStack(spacing: 20) {
            HStack {
                Label(item.referenceLabel, systemImage: item.isQuran ? "book.fill" : "sparkles")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(SakeenahTheme.gold)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(SakeenahTheme.goldSoft))

                Spacer()

                Button {
                    showVirtueSheet = true
                } label: {
                    Label("الفضل", systemImage: "info.circle")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(SakeenahTheme.emerald)
                }
            }

            Text(item.title)
                .font(.headline.weight(.bold))
                .foregroundStyle(SakeenahTheme.textPrimary)
                .multilineTextAlignment(.center)

            Text(store.formattedText(item.text))
                .font(.system(size: store.fontSize, weight: .regular, design: item.isQuran ? .serif : .default))
                .foregroundStyle(SakeenahTheme.textPrimary)
                .lineSpacing(12)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .contentShape(Rectangle())
                .onTapGesture {
                    handleCountTap(for: item)
                }

            Text(item.source)
                .font(.caption)
                .foregroundStyle(SakeenahTheme.textMuted)
        }
        .sakeenahCard(padding: 22, cornerRadius: 24)
    }

    private func readerBottomControls(item: DhikrItem) -> some View {
        let done = store.completedCount(for: item)
        let remaining = store.remainingCount(for: item)
        let isDone = remaining == 0

        return HStack(spacing: 14) {
            Button {
                if currentIndex > 0 {
                    withAnimation { currentIndex -= 1 }
                }
            } label: {
                Image(systemName: "chevron.right")
                    .font(.headline)
                    .foregroundStyle(currentIndex > 0 ? SakeenahTheme.textPrimary : SakeenahTheme.textMuted.opacity(0.4))
                    .frame(width: 48, height: 64)
                    .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(SakeenahTheme.surface))
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(SakeenahTheme.border, lineWidth: 1))
            }
            .disabled(currentIndex == 0)

            Button {
                handleCountTap(for: item)
            } label: {
                HStack(spacing: 14) {
                    ZStack {
                        ProgressRingView(
                            progress: Double(done) / Double(max(1, item.count)),
                            lineWidth: 5,
                            trackColor: Color.white.opacity(0.22),
                            progressColor: isDone ? Color(hex: "#9BF0C2") : Color(hex: "#E9CC89")
                        )
                        .frame(width: 40, height: 40)

                        if isDone {
                            Image(systemName: "checkmark")
                                .font(.footnote.weight(.bold))
                                .foregroundStyle(.white)
                        } else {
                            Text("\(remaining)")
                                .font(.system(.subheadline, design: .rounded).weight(.bold))
                                .foregroundStyle(.white)
                                .monospacedDigit()
                        }
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text(isDone ? "اكتمل الذكر" : "اضغط للعد")
                            .font(.headline.weight(.bold))
                            .foregroundStyle(.white)
                        Text("\(done) من \(item.count)")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.8))
                            .monospacedDigit()
                    }

                    Spacer()
                }
                .padding(.horizontal, 18)
                .frame(height: 64)
                .frame(maxWidth: .infinity)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(isDone ? SakeenahTheme.success : SakeenahTheme.emerald)
                )
            }
            .buttonStyle(.plain)

            Button {
                if currentIndex < items.count - 1 {
                    withAnimation { currentIndex += 1 }
                }
            } label: {
                Image(systemName: "chevron.left")
                    .font(.headline)
                    .foregroundStyle(currentIndex < items.count - 1 ? SakeenahTheme.textPrimary : SakeenahTheme.textMuted.opacity(0.4))
                    .frame(width: 48, height: 64)
                    .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(SakeenahTheme.surface))
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(SakeenahTheme.border, lineWidth: 1))
            }
            .disabled(currentIndex >= items.count - 1)
        }
    }

    private func handleCountTap(for item: DhikrItem) {
        store.refreshDayIfNeeded()
        guard !store.isCompleted(item) else { return }
        let startIndex = currentIndex
        let justCompleted = store.incrementDhikr(item, in: category)
        if justCompleted {
            HapticsManager.success(enabled: store.hapticsEnabled)
            if categoryCompletedAll {
                showToast("أتممت جميع الأذكار، تقبّل الله منك")
            } else if store.autoAdvance && currentIndex < items.count - 1 {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    guard currentIndex == startIndex else { return }
                    withAnimation(.easeInOut(duration: 0.25)) {
                        currentIndex += 1
                    }
                }
            }
        } else {
            HapticsManager.tap(enabled: store.hapticsEnabled, soundEnabled: store.soundEnabled)
        }
    }

    private func virtueSheet(item: DhikrItem) -> some View {
        VStack(spacing: 16) {
            Capsule()
                .fill(SakeenahTheme.border)
                .frame(width: 40, height: 4)
                .padding(.top, 10)

            Label("الفضل والمصدر", systemImage: "sparkles")
                .font(.headline.weight(.bold))
                .foregroundStyle(SakeenahTheme.gold)

            Text(item.virtue)
                .font(.body)
                .foregroundStyle(SakeenahTheme.textPrimary)
                .multilineTextAlignment(.center)
                .lineSpacing(6)
                .padding(.horizontal, 24)

            Text("المصدر: \(item.source)")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(SakeenahTheme.emerald)

            Spacer()
        }
        .frame(maxWidth: .infinity)
        .background(SakeenahTheme.background.ignoresSafeArea())
        .presentationDetents([.height(260)])
        .environment(\.layoutDirection, .rightToLeft)
    }

    private func showToast(_ text: String) {
        withAnimation { toastMessage = text }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
            withAnimation { toastMessage = nil }
        }
    }

    @MainActor
    private func prepareAndShareImage(for item: DhikrItem) {
        let card = DhikrShareCard(
            title: item.title,
            text: store.formattedText(item.text),
            source: item.source
        )
        let renderer = ImageRenderer(content: card)
        renderer.scale = 2.0
        if let image = renderer.uiImage {
            renderedShareImage = image
            showShareSheet = true
        }
    }
}

/// UIKit share sheet wrapper for rendered Dhikr image cards.
struct ActivityShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
