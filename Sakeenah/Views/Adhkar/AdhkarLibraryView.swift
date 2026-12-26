import SwiftUI

struct AdhkarLibraryView: View {
    @EnvironmentObject private var store: DhikrStore
    @State private var searchText = ""
    @State private var selectedFilter: LibraryFilter = .categories
    @State private var showAddCustom = false

    enum LibraryFilter: String, CaseIterable, Identifiable {
        case categories = "الأقسام"
        case favorites = "المفضلة"
        case custom = "أذكاري الخاصة"

        var id: String { rawValue }
    }

    private var normalizedQuery: String {
        ArabicTextHelper.normalizeForSearch(searchText)
    }

    private var searchMatches: [(item: DhikrItem, category: DhikrCategory?)] {
        guard !normalizedQuery.isEmpty else { return [] }
        var results: [(DhikrItem, DhikrCategory?)] = []
        for cat in store.categories {
            for item in cat.items {
                if ArabicTextHelper.normalizeForSearch(item.title).contains(normalizedQuery) ||
                    ArabicTextHelper.normalizeForSearch(item.text).contains(normalizedQuery) {
                    results.append((item, cat))
                }
            }
        }
        for custom in store.customAdhkar {
            let item = custom.asDhikrItem()
            if ArabicTextHelper.normalizeForSearch(item.title).contains(normalizedQuery) ||
                ArabicTextHelper.normalizeForSearch(item.text).contains(normalizedQuery) {
                results.append((item, nil))
            }
        }
        return results
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    Picker("التصفية", selection: $selectedFilter) {
                        ForEach(LibraryFilter.allCases) { filter in
                            Text(filter.rawValue).tag(filter)
                        }
                    }
                    .pickerStyle(.segmented)

                    if !normalizedQuery.isEmpty {
                        searchResultsSection
                    } else {
                        switch selectedFilter {
                        case .categories:
                            categoriesListSection
                        case .favorites:
                            favoritesSection
                        case .custom:
                            customSection
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
            .background(SakeenahTheme.background.ignoresSafeArea())
            .navigationTitle("مكتبة الأذكار")
            .searchable(text: $searchText, prompt: "ابحث عن ذكر أو دعاء")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showAddCustom = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                            .foregroundStyle(SakeenahTheme.emerald)
                    }
                    .accessibilityLabel("إضافة ذكر خاص")
                }
            }
            .sheet(isPresented: $showAddCustom) {
                AddCustomDhikrView()
            }
        }
    }

    private var categoriesListSection: some View {
        LazyVStack(spacing: 12) {
            ForEach(store.categories) { category in
                NavigationLink {
                    AdhkarReaderView(category: category)
                } label: {
                    let progress = store.categoryProgress(for: category)
                    let doneCount = category.items.filter { store.isCompleted($0) }.count

                    HStack(spacing: 14) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(category.color.opacity(0.15))
                                .frame(width: 50, height: 50)
                            Image(systemName: category.icon)
                                .font(.system(size: 21))
                                .foregroundStyle(category.color)
                        }

                        VStack(alignment: .leading, spacing: 5) {
                            HStack {
                                Text(category.title)
                                    .font(.headline.weight(.semibold))
                                    .foregroundStyle(SakeenahTheme.textPrimary)
                                Spacer()
                                if progress >= 1.0 {
                                    Image(systemName: "checkmark.seal.fill")
                                        .foregroundStyle(SakeenahTheme.success)
                                } else {
                                    Text("\(doneCount)/\(category.items.count)")
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(SakeenahTheme.textMuted)
                                        .monospacedDigit()
                                }
                            }

                            Text(category.subtitle)
                                .font(.caption)
                                .foregroundStyle(SakeenahTheme.textSecondary)

                            ProgressView(value: progress)
                                .tint(category.color)
                        }
                    }
                    .sakeenahCard(padding: 14, cornerRadius: 20)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var favoritesSection: some View {
        Group {
            if store.favoriteItems.isEmpty {
                ContentUnavailableView(
                    "لا توجد مفضلات بعد",
                    systemImage: "heart.slash",
                    description: Text("اضغط على أيقونة القلب داخل أي ذكر لحفظه هنا للوصول السريع.")
                )
                .padding(.top, 40)
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(store.favoriteItems) { item in
                        NavigationLink {
                            AdhkarReaderView(customTitle: "المفضلة", standaloneItems: store.favoriteItems, initialIndex: store.favoriteItems.firstIndex(of: item) ?? 0)
                        } label: {
                            dhikrPreviewRow(item: item)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var customSection: some View {
        VStack(spacing: 12) {
            Button {
                showAddCustom = true
            } label: {
                Label("إضافة ذكر أو دعاء خاص", systemImage: "plus.circle.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(SakeenahTheme.emerald)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(SakeenahTheme.emerald.opacity(0.4), style: StrokeStyle(lineWidth: 1.5, dash: [6]))
                    )
            }
            .buttonStyle(.plain)

            if store.customAdhkar.isEmpty {
                ContentUnavailableView(
                    "قائمتك الخاصة فارغة",
                    systemImage: "square.and.pencil",
                    description: Text("أضف أدعيتك اليومية أو أورادك الخاصة بعدد التكرار الذي تريده.")
                )
                .padding(.top, 24)
            } else {
                let items = store.customAdhkar.map { $0.asDhikrItem() }
                ForEach(store.customAdhkar) { custom in
                    HStack(spacing: 10) {
                        NavigationLink {
                            AdhkarReaderView(
                                customTitle: "أذكاري الخاصة",
                                standaloneItems: items,
                                initialIndex: items.firstIndex(where: { $0.id == "custom_\(custom.id.uuidString)" }) ?? 0
                            )
                        } label: {
                            dhikrPreviewRow(item: custom.asDhikrItem())
                        }
                        .buttonStyle(.plain)

                        Button(role: .destructive) {
                            store.deleteCustomDhikr(id: custom.id)
                        } label: {
                            Image(systemName: "trash")
                                .font(.footnote)
                                .foregroundStyle(SakeenahTheme.danger)
                                .padding(10)
                        }
                    }
                }
            }
        }
    }

    private var searchResultsSection: some View {
        Group {
            if searchMatches.isEmpty {
                ContentUnavailableView.search(text: searchText)
                    .padding(.top, 36)
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(Array(searchMatches.enumerated()), id: \.offset) { _, match in
                        NavigationLink {
                            if let cat = match.category {
                                AdhkarReaderView(
                                    category: cat,
                                    initialIndex: cat.items.firstIndex(of: match.item) ?? 0
                                )
                            } else {
                                AdhkarReaderView(customTitle: "نتائج البحث", standaloneItems: [match.item], initialIndex: 0)
                            }
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                if let cat = match.category {
                                    Text(cat.title)
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(SakeenahTheme.gold)
                                }
                                dhikrPreviewRow(item: match.item)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func dhikrPreviewRow(item: DhikrItem) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(item.title)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(SakeenahTheme.textPrimary)
                Spacer()
                Text("×\(item.count)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(SakeenahTheme.emerald)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(SakeenahTheme.emeraldSoft))
            }
            Text(store.formattedText(item.text))
                .font(.footnote)
                .foregroundStyle(SakeenahTheme.textSecondary)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .sakeenahCard(padding: 14, cornerRadius: 18)
    }
}
