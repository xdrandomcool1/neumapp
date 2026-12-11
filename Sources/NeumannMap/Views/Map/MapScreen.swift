import SwiftUI
import NeumannCore

/// "Térkép" tab: full-bleed floor plan with floating glass controls.
///
/// Layout: floor name and zoom buttons at the top, the floor switcher and the legend button
/// at the bottom (within thumb reach). The controls are laid out inside the safe area, so
/// they never cover the status bar or the tab bar; only the map itself runs edge to edge.
struct MapScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(\.colorScheme) private var scheme
    @State private var viewport = MapViewport.fitted
    @State private var showsLegend = false
    @State private var routeCardHeight: CGFloat = 0

    private enum Metrics {
        static let barHeight: CGFloat = 52
        static let edge: CGFloat = 16
        static let gap: CGFloat = 12
    }

    var body: some View {
        // The reader is NOT ignoring the safe area: that way `safeAreaInsets` reports the real
        // status bar / tab bar insets. Only the map below opts out of the safe area.
        GeometryReader { proxy in
            let safe = proxy.safeAreaInsets
            // Area of the full-screen map that is covered by bars and controls; the plan is
            // fitted inside the rest.
            let insets = EdgeInsets(
                top: safe.top + 8 + Metrics.barHeight + Metrics.gap
                    + (showsRouteCard ? routeCardHeight + Metrics.gap : 0),
                leading: safe.leading + Metrics.edge,
                bottom: safe.bottom + Metrics.gap + Metrics.barHeight + Metrics.gap,
                trailing: safe.trailing + Metrics.edge
            )

            ZStack {
                Palette.mapBackground(scheme)

                FloorPlanView(
                    plan: SchoolCatalog.plan(for: model.selectedFloor),
                    viewport: $viewport,
                    highlightedRoomID: model.highlightedRoomID,
                    overlay: RouteOverlay(model: model),
                    focusRequest: model.focusRequest,
                    contentInsets: insets,
                    onSelectRoom: { room in model.selectOnMap(room) },
                    onTapEmpty: {
                        model.clearSelection()
                        if showsLegend {
                            withAnimation(.smooth(duration: 0.25)) { showsLegend = false }
                        }
                    },
                    onFocusHandled: { request in model.consumeFocusRequest(request) }
                )
                .id(model.selectedFloor)
                .transition(.opacity)
            }
            .animation(.smooth(duration: 0.3), value: model.selectedFloor)
            .ignoresSafeArea()

            VStack(spacing: 0) {
                topBar
                if showsRouteCard {
                    RouteCard()
                        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { routeCardHeight = $0 }
                        .padding(.top, Metrics.gap)
                }
                Spacer(minLength: Metrics.gap)
                bottomBar
            }
            .padding(.horizontal, Metrics.edge)
            .padding(.top, 8)
            .padding(.bottom, Metrics.gap)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .modifier(LegacyTabBarBackground())
        .sensoryFeedback(.selection, trigger: model.selectedFloor)
    }

    private var showsRouteCard: Bool {
        model.route != nil || model.isPickingLocation
    }

    // MARK: - Top bar

    private var topBar: some View {
        GlassGroup(spacing: Metrics.gap) {
            HStack(spacing: Metrics.gap) {
                FloorTitle(floor: model.selectedFloor)
                    .animation(.smooth(duration: 0.25), value: model.selectedFloor)
                Spacer(minLength: 0)
                MapZoomControls(
                    canReset: !viewport.isFitted,
                    zoomIn: { withAnimation(.smooth(duration: 0.35)) { viewport = viewport.zoomed(by: 1.6) } },
                    zoomOut: { withAnimation(.smooth(duration: 0.35)) { viewport = viewport.zoomed(by: 1 / 1.6) } },
                    reset: { withAnimation(.smooth(duration: 0.4)) { viewport = .fitted } }
                )
            }
        }
    }

    // MARK: - Bottom bar

    private var bottomBar: some View {
        GlassGroup(spacing: Metrics.gap) {
            HStack(alignment: .bottom, spacing: 8) {
                FloorSwitcher(selection: Binding(
                    get: { model.selectedFloor },
                    set: { newFloor in
                        model.selectFloor(newFloor)
                        withAnimation(.smooth) { viewport = .fitted }
                    }
                ))
                .frame(maxWidth: 420)

                RoundGlassButton(
                    systemImage: showsLegend ? "xmark" : "square.grid.2x2",
                    label: showsLegend ? "Jelmagyarázat elrejtése" : "Jelmagyarázat",
                    isActive: showsLegend
                ) {
                    withAnimation(.smooth(duration: 0.25)) {
                        showsLegend.toggle()
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .overlay(alignment: .bottomTrailing) {
            if showsLegend {
                LegendCard(floor: model.selectedFloor)
                    .padding(.bottom, Metrics.barHeight + 8)
                    .transition(.opacity.combined(with: .offset(y: 8)))
            }
        }
    }
}
