import AppKit
import EQCore
import SwiftUI

// Glass design language (Lagoon Glass) for themes whose palette has `glass` set.
// - macOS 26+: panels use the system Liquid Glass material (`.glassEffect`).
// - macOS 14–15: panels fall back to the frosted `.ultraThinMaterial`.
// - Reduce Transparency: panels become solid, tinted surfaces.
// The window follows the system light/dark appearance.

extension Color {
    /// A colour that switches with the window's light/dark appearance.
    init(_ c: AppearanceColor, opacity: Double = 1) {
        self.init(nsColor: NSColor(name: nil) { appearance in
            let dark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            return NSColor(Color(hex: dark ? c.dark : c.light)).withAlphaComponent(opacity)
        })
    }
}

/// The tinted ground with soft colour light behind the glass.
struct GlassBackground: View {
    let style: GlassStyle
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        // Blob placement as fractions of the window, so it scales with any size.
        let spots: [(x: CGFloat, y: CGFloat, size: CGFloat)] = [(0.15, 0.1, 0.45), (0.85, 0.45, 0.4), (0.3, 0.95, 0.45)]
        GeometryReader { geo in
            ZStack {
                Color(style.ground)
                ForEach(Array(zip(style.blobs, spots).enumerated()), id: \.offset) { _, item in
                    let (color, spot) = item
                    let d = max(geo.size.width, geo.size.height) * spot.size
                    Circle()
                        .fill(Color(color, opacity: scheme == .dark ? 0.40 : 0.50))
                        .frame(width: d, height: d)
                        .blur(radius: 70)
                        .position(x: geo.size.width * spot.x, y: geo.size.height * spot.y)
                }
            }
            // Performance: flatten the blurred blobs into one GPU-rendered layer so
            // the blur isn't recomputed when content above it redraws.
            .drawingGroup()
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

/// Glass surface for panels: rounded, translucent, with a 1px light border.
struct GlassPanel: ViewModifier {
    let style: GlassStyle
    var cornerRadius: CGFloat = 16
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        let dark = scheme == .dark
        surface(content, shape: shape, dark: dark)
            .overlay(shape.strokeBorder(Color.white.opacity(dark ? 0.16 : 0.80), lineWidth: 1))
    }

    /// Picks the panel material: solid, system Liquid Glass (macOS 26+), or frosted fallback.
    /// Performance: the shadow sits on the static background shape, not on the
    /// content, so a live visualizer inside the panel doesn't redraw the shadow.
    @ViewBuilder
    private func surface(_ content: Content, shape: RoundedRectangle, dark: Bool) -> some View {
        let shadow = dark ? Color.black.opacity(0.45) : Color(hex: "#062421").opacity(0.10)
        if reduceTransparency {
            // Solid, ground-tinted surface instead of see-through glass.
            content.background {
                shape.fill(Color(style.ground)).shadow(color: shadow, radius: 12, y: 8)
                shape.fill(Color.white.opacity(dark ? 0.10 : 0.85))
            }
        } else if #available(macOS 26.0, *) {
            // Liquid Glass draws its own depth, so no extra shadow.
            content.glassEffect(.regular, in: .rect(cornerRadius: cornerRadius))
        } else {
            content.background {
                shape.fill(.ultraThinMaterial).shadow(color: shadow, radius: 12, y: 8)
                shape.fill(Color.white.opacity(dark ? 0.08 : 0.55))   // glass tint
            }
        }
    }
}

/// Every `GroupBox` in the app becomes a glass card: title on top, content below.
struct GlassGroupBoxStyle: GroupBoxStyle {
    let style: GlassStyle

    func makeBody(configuration: Configuration) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            configuration.label.font(.headline)
            configuration.content
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .modifier(GlassPanel(style: style))
    }
}
