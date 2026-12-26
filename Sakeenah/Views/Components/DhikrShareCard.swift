import SwiftUI

/// Styled Islamic card designed for crisp export via SwiftUI ImageRenderer to WhatsApp/X/Instagram.
struct DhikrShareCard: View {
    let title: String
    let text: String
    let source: String

    var body: some View {
        ZStack {
            SakeenahTheme.heroGradient
            GeometricPatternView(tint: Color(hex: "#D8B36A"), opacity: 0.14)

            VStack(spacing: 24) {
                HStack(spacing: 8) {
                    Image(systemName: "sparkles")
                        .font(.subheadline)
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                    Image(systemName: "sparkles")
                        .font(.subheadline)
                }
                .foregroundStyle(Color(hex: "#E4C580"))

                Text(text)
                    .font(.system(size: 26, weight: .medium, design: .serif))
                    .foregroundStyle(Color(hex: "#FAF6EE"))
                    .multilineTextAlignment(.center)
                    .lineSpacing(14)
                    .padding(.horizontal, 12)

                Rectangle()
                    .fill(Color(hex: "#D8B36A").opacity(0.45))
                    .frame(width: 90, height: 1)

                VStack(spacing: 6) {
                    Text(source)
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(Color(hex: "#E4C580").opacity(0.95))

                    Text("تطبيق سكينة للأذكار")
                        .font(.caption)
                        .foregroundStyle(Color(hex: "#FAF6EE").opacity(0.6))
                }
            }
            .padding(36)
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(Color(hex: "#D8B36A").opacity(0.4), lineWidth: 1.5)
                    .padding(14)
            )
        }
        .frame(width: 540)
        .environment(\.layoutDirection, .rightToLeft)
    }
}
