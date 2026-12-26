import SwiftUI

struct AsmaulHusnaView: View {
    @EnvironmentObject private var store: DhikrStore
    @State private var searchText = ""
    @State private var selectedName: NameOfAllah?

    private var filteredNames: [NameOfAllah] {
        let query = ArabicTextHelper.normalizeForSearch(searchText)
        guard !query.isEmpty else { return store.namesOfAllah }
        return store.namesOfAllah.filter { item in
            ArabicTextHelper.normalizeForSearch(item.name).contains(query) ||
            ArabicTextHelper.normalizeForSearch(item.meaning).contains(query)
        }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                ZStack {
                    SakeenahTheme.heroGradient
                    GeometricPatternView(tint: Color(hex: "#E4C580"), opacity: 0.14)
                    VStack(spacing: 6) {
                        Text("اللَّهُ")
                            .font(.system(size: 40, weight: .bold, design: .serif))
                            .foregroundStyle(Color(hex: "#E8CB88"))
                        Text("وَلِلَّهِ الْأَسْمَاءُ الْحُسْنَىٰ فَادْعُوهُ بِهَا")
                            .font(.subheadline)
                            .foregroundStyle(Color(hex: "#FAF6EE").opacity(0.9))
                    }
                    .padding(.vertical, 22)
                }
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))

                LazyVGrid(
                    columns: [
                        GridItem(.flexible(), spacing: 10),
                        GridItem(.flexible(), spacing: 10),
                        GridItem(.flexible(), spacing: 10)
                    ],
                    spacing: 10
                ) {
                    ForEach(filteredNames) { item in
                        Button {
                            selectedName = item
                            HapticsManager.tap(enabled: store.hapticsEnabled)
                        } label: {
                            VStack(spacing: 6) {
                                Text("\(item.id)")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(SakeenahTheme.gold)
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 2)
                                    .background(Capsule().fill(SakeenahTheme.goldSoft))

                                Text(store.formattedText(item.name))
                                    .font(.system(size: 18, weight: .semibold, design: .serif))
                                    .foregroundStyle(SakeenahTheme.textPrimary)
                                    .minimumScaleFactor(0.7)
                                    .lineLimit(2)
                                    .multilineTextAlignment(.center)
                            }
                            .frame(maxWidth: .infinity, minHeight: 88)
                            .sakeenahCard(padding: 10, cornerRadius: 16)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(16)
        }
        .background(SakeenahTheme.background.ignoresSafeArea())
        .navigationTitle("أسماء الله الحسنى")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $searchText, prompt: "ابحث في الأسماء أو المعاني")
        .sheet(item: $selectedName) { item in
            VStack(spacing: 18) {
                Capsule()
                    .fill(SakeenahTheme.border)
                    .frame(width: 40, height: 4)
                    .padding(.top, 10)

                Text("\(item.id) من ٩٩")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(SakeenahTheme.gold)

                Text(store.formattedText(item.name))
                    .font(.system(size: 42, weight: .bold, design: .serif))
                    .foregroundStyle(SakeenahTheme.emerald)

                Text(item.meaning)
                    .font(.body)
                    .foregroundStyle(SakeenahTheme.textPrimary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(6)
                    .padding(.horizontal, 24)

                Spacer()
            }
            .frame(maxWidth: .infinity)
            .background(SakeenahTheme.background.ignoresSafeArea())
            .presentationDetents([.height(270)])
            .environment(\.layoutDirection, .rightToLeft)
        }
    }
}
