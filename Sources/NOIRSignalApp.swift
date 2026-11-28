import SwiftUI

@main
struct NOIRSignalApp: App {
    @StateObject private var appState = AppState()
    
    var body: some Scene {
        WindowGroup {
            MainTabView()
                .environmentObject(appState)
                .tint(appState.selectedTheme.color)
                .preferredColorScheme(appState.appearanceMode.colorScheme)
        }
    }
}

enum AppearanceMode: String, CaseIterable, Identifiable {
    case system = "تلقائي"
    case dark = "داكن"
    case light = "فاتح"
    
    var id: String { rawValue }
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .dark: return .dark
        case .light: return .light
        }
    }
}

struct ThemeAccent: Identifiable, Hashable {
    let id: String
    let name: String
    let hex: String
    
    var color: Color { Color(hex: hex) }
    
    static let allThemes: [ThemeAccent] = [
        ThemeAccent(id: "cyan", name: "أزرق سماوي", hex: "#00D2FF"),
        ThemeAccent(id: "emerald", name: "أخضر زمردي", hex: "#10B981"),
        ThemeAccent(id: "purple", name: "بنفسجي ملكي", hex: "#8B5CF6"),
        ThemeAccent(id: "orange", name: "برتقالي ناري", hex: "#F97316"),
        ThemeAccent(id: "gold", name: "ذهبي", hex: "#EAB308"),
        ThemeAccent(id: "crimson", name: "أحمر قرمزي", hex: "#EF4444"),
        ThemeAccent(id: "pink", name: "وردي نيون", hex: "#EC4899"),
        ThemeAccent(id: "teal", name: "تركوازي", hex: "#14B8A6"),
        ThemeAccent(id: "indigo", name: "نيلي", hex: "#6366F1"),
        ThemeAccent(id: "lime", name: "ليموني", hex: "#84CC16"),
        ThemeAccent(id: "copper", name: "نحاسي", hex: "#D97706"),
        ThemeAccent(id: "silver", name: "فضي", hex: "#94A3B8"),
        ThemeAccent(id: "navy", name: "كحلي", hex: "#2563EB"),
        ThemeAccent(id: "burgundy", name: "عنابي", hex: "#9F1239"),
        ThemeAccent(id: "mint", name: "نعناعي", hex: "#34D399"),
        ThemeAccent(id: "titanium", name: "تيتانيوم", hex: "#71717A")
    ]
}

extension Color {
    init(hex: String) {
        let scanner = Scanner(string: hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted))
        var rgbValue: UInt64 = 0
        scanner.scanHexInt64(&rgbValue)
        let r = Double((rgbValue & 0xFF0000) >> 16) / 255.0
        let g = Double((rgbValue & 0x00FF00) >> 8) / 255.0
        let b = Double(rgbValue & 0x0000FF) / 255.0
        self.init(red: r, green: g, blue: b)
    }
}

// تعديل موحد لتأثير الزجاج السائل iOS 27 Liquid Glass
struct LiquidGlassModifier: ViewModifier {
    var cornerRadius: CGFloat = 24
    var accent: Color = .cyan
    var isHighlighted: Bool = false
    
    func body(content: Content) -> some View {
        content
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: isHighlighted
                                ? [Color(hex: "#00A8FF"), Color(hex: "#00D2FF").opacity(0.6), Color(hex: "#00A8FF")]
                                : [.white.opacity(0.42), .white.opacity(0.08), accent.opacity(0.28)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: isHighlighted ? 2.2 : 1
                    )
            )
            .shadow(color: isHighlighted ? Color(hex: "#00A8FF").opacity(0.35) : .black.opacity(0.14), radius: 14, y: 6)
    }
}

extension View {
    func liquidGlass(cornerRadius: CGFloat = 24, accent: Color = .cyan, isHighlighted: Bool = false) -> some View {
        modifier(LiquidGlassModifier(cornerRadius: cornerRadius, accent: accent, isHighlighted: isHighlighted))
    }
}
