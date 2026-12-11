import SwiftUI

// Liquid Glass helpers.
//
// - On iOS 26+ the real `glassEffect` / glass button styles are used.
// - On iOS 17–25 a Material based look is used instead.
// - `#if compiler(>=6.2)` keeps the project compiling with older SDKs (Xcode 16 / Swift 6.0–6.1)
//   that do not know the iOS 26 symbols at all; with such an SDK the fallback is always used.
//
// The version split lives in these small modifiers (never in an `.if {}` helper), so view
// identity stays stable.

extension View {
    /// Floating chrome surface (glass on iOS 26+, ultra-thin material before).
    func glassSurface<S: Shape>(in shape: S, interactive: Bool = false) -> some View {
        modifier(GlassSurfaceModifier(shape: shape, interactive: interactive))
    }

    /// Primary call-to-action button style (`.glassProminent` / `.borderedProminent`).
    func prominentActionStyle() -> some View {
        modifier(ProminentActionStyleModifier())
    }

    /// Secondary button style (`.glass` / `.bordered`).
    func secondaryActionStyle() -> some View {
        modifier(SecondaryActionStyleModifier())
    }
}

struct GlassSurfaceModifier<S: Shape>: ViewModifier {
    let shape: S
    let interactive: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            content.glassEffect(interactive ? Glass.regular.interactive() : Glass.regular, in: shape)
        } else {
            materialFallback(content)
        }
        #else
        materialFallback(content)
        #endif
    }

    private func materialFallback(_ content: Content) -> some View {
        content
            .background(.regularMaterial, in: shape)
            .overlay {
                shape.stroke(Color.primary.opacity(0.08), lineWidth: 0.5)
            }
            .shadow(color: Color.black.opacity(0.10), radius: 10, x: 0, y: 4)
    }
}

struct ProminentActionStyleModifier: ViewModifier {
    @ViewBuilder
    func body(content: Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            content.buttonStyle(.glassProminent)
        } else {
            content.buttonStyle(.borderedProminent)
        }
        #else
        content.buttonStyle(.borderedProminent)
        #endif
    }
}

struct SecondaryActionStyleModifier: ViewModifier {
    @ViewBuilder
    func body(content: Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            content.buttonStyle(.glass)
        } else {
            content.buttonStyle(.bordered)
        }
        #else
        content.buttonStyle(.bordered)
        #endif
    }
}

/// Groups nearby glass surfaces so they sample the backdrop together (iOS 26+).
struct GlassGroup<Content: View>: View {
    var spacing: CGFloat = 16
    @ViewBuilder var content: Content

    var body: some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: spacing) {
                content
            }
        } else {
            content
        }
        #else
        content
        #endif
    }
}

/// Before iOS 26 a tab bar over non-scrolling content is fully transparent; on the map this
/// would let room labels show through the tab items, so make its background visible there.
/// On iOS 26+ the floating Liquid Glass tab bar is left untouched.
struct LegacyTabBarBackground: ViewModifier {
    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content
        } else {
            content.toolbarBackground(.visible, for: .tabBar)
        }
    }
}
