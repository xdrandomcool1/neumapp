import SwiftUI
import NeumannCore

/// "Térkép" tab: full-bleed floor plan with floating glass controls.
struct MapScreen: View {
    @Environment(AppModel.self) private var model
    @State private var viewport = MapViewport.fitted
    @State private var showsLegend = false

    var body: some View {
        GeometryReader { proxy in
            let safe = proxy.safeAreaInsets
            // Leave space for the floor picker at the top and the controls at the bottom.
            let insets = EdgeInsets(
                top: safe.top + 64,
                leading: safe.leading + 12,
                bottom: safe.bottom + 16,
                trailing: safe.trailing + 12
            )

            ZStack {
                MapBackground()

                FloorPlanView(
                    plan: SchoolCatalog.plan(for: model.selectedFloor),
                    viewport: $viewport,
                    highlightedRoomID: model.highlightedRoomID,
                    focusRequest: model.focusRequest,
                    contentInsets: insets,
                    onSelectRoom: { room in model.selectOnMap(room) },
                    onTapEmpty: { model.clearSelection() },
                    onFocusHandled: { request in model.consumeFocusRequest(request) }
                )
                .id(model.selectedFloor)
                .transition(.asymmetric(
                    insertion: .opacity.combined(with: .scale(scale: 0.97)),
                    removal: .opacity
                ))
            }
            .animation(.smooth(duration: 0.35), value: model.selectedFloor)
            .overlay(alignment: .top) {
                header
                    .padding(.top, safe.top + 8)
                    .padding(.horizontal, 16)
            }
            .overlay(alignment: .bottom) {
                bottomBar
                    .padding(.bottom, safe.bottom + 12)
                    .padding(.horizontal, 16)
            }
        }
        // The reader itself spans the whole screen so `safeAreaInsets` reports the real insets;
        // the map draws edge-to-edge underneath the floating controls and the tab bar.
        .ignoresSafeArea()
        .modifier(LegacyTabBarBackground())
        .sensoryFeedback(.selection, trigger: model.selectedFloor)
    }

    // MARK: - Header

    private var header: some View {
        FloorPicker(selection: Binding(
            get: { model.selectedFloor },
            set: { newFloor in
                model.selectFloor(newFloor)
                withAnimation(.smooth) { viewport = .fitted }
            }
        ))
    }

    // MARK: - Bottom controls

    private var bottomBar: some View {
        GlassGroup(spacing: 12) {
            HStack(alignment: .bottom, spacing: 12) {
                VStack(alignment: .leading, spacing: 10) {
                    if showsLegend {
                        LegendCard(floor: model.selectedFloor)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                    HStack(spacing: 10) {
                        RoundGlassButton(systemImage: showsLegend ? "xmark" : "paintpalette.fill",
                                         label: showsLegend ? "Jelmagyarázat elrejtése" : "Jelmagyarázat") {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                                showsLegend.toggle()
                            }
                        }
                        RoundGlassButton(systemImage: "magnifyingglass", label: "Keresés") {
                            model.selectedTab = .search
                        }
                    }
                }

                Spacer(minLength: 0)

                MapZoomControls(
                    canReset: !viewport.isFitted,
                    zoomIn: { withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { viewport = viewport.zoomed(by: 1.6) } },
                    zoomOut: { withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { viewport = viewport.zoomed(by: 1 / 1.6) } },
                    reset: { withAnimation(.spring(response: 0.5, dampingFraction: 0.88)) { viewport = .fitted } }
                )
            }
        }
    }
}

/// Soft gradient with a faint dot grid – a "blueprint" backdrop that also gives the glass
/// controls something to refract.
struct MapBackground: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Palette.mapBackgroundTop(scheme), Palette.mapBackgroundBottom(scheme)],
                startPoint: .top,
                endPoint: .bottom
            )
            Canvas { context, size in
                let spacing: CGFloat = 22
                let dot = Palette.gridDot(scheme)
                var y: CGFloat = spacing / 2
                while y < size.height {
                    var x: CGFloat = spacing / 2
                    while x < size.width {
                        context.fill(Path(ellipseIn: CGRect(x: x - 1, y: y - 1, width: 2, height: 2)), with: .color(dot))
                        x += spacing
                    }
                    y += spacing
                }
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}
