import EQCore
import SwiftUI

extension Color {
    init(hex: String) {
        let h = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        let v = UInt64(h, radix: 16) ?? 0
        self.init(.sRGB, red: Double((v >> 16) & 0xFF) / 255, green: Double((v >> 8) & 0xFF) / 255,
                  blue: Double(v & 0xFF) / 255, opacity: 1)
    }
}

struct AppTheme {
    let palette: ThemePalette
    var accent: Color { Color(hex: palette.accent) }
    var gradient: [Color] { palette.gradient.map(Color.init(hex:)) }
    var background: [Color]? { palette.background?.map(Color.init(hex:)) }
    /// Colour for tinted controls and accent text. Glass themes use the darker
    /// "ink" accent so text stays readable (WCAG AA) on the light ground.
    var tint: Color { palette.glass.map { Color($0.accentInk) } ?? accent }

    static func named(_ id: String) -> AppTheme { AppTheme(palette: .named(id)) }
}

private struct ThemeKey: EnvironmentKey { static let defaultValue = AppTheme.named("classic") }
extension EnvironmentValues {
    var theme: AppTheme {
        get { self[ThemeKey.self] }
        set { self[ThemeKey.self] = newValue }
    }
}

struct Themed: ViewModifier {
    let theme: AppTheme
    func body(content: Content) -> some View {
        let styled = content
            .environment(\.theme, theme)
            .tint(theme.tint)
            .background { ThemeBackground(theme: theme) }
            .preferredColorScheme(theme.palette.isDark ? .dark : nil)
        if let glass = theme.palette.glass {
            styled.groupBoxStyle(GlassGroupBoxStyle(style: glass))
        } else {
            styled
        }
    }
}

/// The window background for a theme: a gradient for dark themes, the tinted
/// glass ground for glass themes, nothing (system default) otherwise.
struct ThemeBackground: View {
    let theme: AppTheme

    var body: some View {
        if let glass = theme.palette.glass {
            GlassBackground(style: glass)
        } else if let bg = theme.background {
            LinearGradient(colors: bg, startPoint: .top, endPoint: .bottom).ignoresSafeArea()
        }
    }
}
