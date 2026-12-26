import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// Serene Islamic manuscript color palette adapting automatically to Light & Dark modes.
enum SakeenahTheme {
    // MARK: - Dynamic Surfaces
    static let background = dynamicColor(light: "#F7F3EB", dark: "#0D1513")
    static let surface = dynamicColor(light: "#FFFDF9", dark: "#16221F")
    static let surfaceSecondary = dynamicColor(light: "#EFE9DC", dark: "#1D2D29")
    static let border = dynamicColor(light: "#E2D9C8", dark: "#263B35")

    // MARK: - Brand Accents
    static let emerald = dynamicColor(light: "#1B5E4B", dark: "#4CA687")
    static let emeraldDeep = Color(hex: "#124235")
    static let emeraldSoft = dynamicColor(light: "#E5EFEA", dark: "#1A322B")
    static let gold = dynamicColor(light: "#B38A3E", dark: "#D8B36A")
    static let goldSoft = dynamicColor(light: "#F5ECDA", dark: "#2F281A")

    // MARK: - Typography Ink
    static let textPrimary = dynamicColor(light: "#1D2420", dark: "#F1ECE2")
    static let textSecondary = dynamicColor(light: "#5A6660", dark: "#A8B5AE")
    static let textMuted = dynamicColor(light: "#859089", dark: "#72807A")

    // MARK: - Semantic
    static let success = dynamicColor(light: "#217A54", dark: "#57C08E")
    static let danger = dynamicColor(light: "#A63D40", dark: "#E07A7D")

    private static func dynamicColor(light: String, dark: String) -> Color {
        #if canImport(UIKit)
        Color(UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(Color(hex: hex))
        })
        #else
        Color(hex: light)
        #endif
    }

    static var heroGradient: LinearGradient {
        LinearGradient(
            colors: [Color(hex: "#164E3E"), Color(hex: "#0E342A")],
            startPoint: .topTrailing,
            endPoint: .bottomLeading
        )
    }
}

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch cleaned.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 27, 94, 75)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255.0,
            green: Double(g) / 255.0,
            blue: Double(b) / 255.0,
            opacity: Double(a) / 255.0
        )
    }
}

/// Shared card styling for consistent elevation and hairline borders.
struct SakeenahCardModifier: ViewModifier {
    var padding: CGFloat = 16
    var cornerRadius: CGFloat = 20

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(SakeenahTheme.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(SakeenahTheme.border.opacity(0.8), lineWidth: 1)
            )
    }
}

extension View {
    func sakeenahCard(padding: CGFloat = 16, cornerRadius: CGFloat = 20) -> some View {
        modifier(SakeenahCardModifier(padding: padding, cornerRadius: cornerRadius))
    }
}
