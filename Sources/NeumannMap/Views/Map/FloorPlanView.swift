import SwiftUI
import NeumannCore

/// Interactive floor plan: pinch to zoom (anchored at the fingers), drag to pan with a little
/// momentum, double-tap to zoom in / reset, tap a room to select it.
struct FloorPlanView: View {
    let plan: FloorPlan
    @Binding var viewport: MapViewport
    let highlightedRoomID: String?
    let overlay: RouteOverlay
    let focusRequest: MapFocusRequest?
    /// Area covered by floating controls / bars; the plan is fitted inside the rest.
    let contentInsets: EdgeInsets
    let onSelectRoom: (Room) -> Void
    let onTapEmpty: () -> Void
    let onFocusHandled: (MapFocusRequest) -> Void

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var pinchStart: MapViewport?
    @State private var dragAnchor: DragAnchor?

    private struct DragAnchor {
        var viewport: MapViewport
        var translation: CGSize
    }

    var body: some View {
        GeometryReader { proxy in
            let layout = PlanLayout(plan: plan, viewSize: proxy.size, insets: contentInsets)

            PlanCanvas(
                plan: plan,
                layout: layout,
                zoom: viewport.zoom,
                offset: viewport.offset,
                highlightedRoomID: highlightedRoomID,
                scheme: colorScheme,
                reduceMotion: reduceMotion,
                overlay: overlay
            )
            .contentShape(Rectangle())
            .gesture(tapGesture(layout: layout))
            .simultaneousGesture(dragGesture(layout: layout))
            .simultaneousGesture(magnifyGesture(layout: layout))
            .onAppear {
                handleFocus(focusRequest, layout: layout)
            }
            .onChange(of: focusRequest) { _, newValue in
                handleFocus(newValue, layout: layout)
            }
            .onChange(of: proxy.size) { _, newSize in
                // Rotation / first real layout: apply a still pending focus request.
                let newLayout = PlanLayout(plan: plan, viewSize: newSize, insets: contentInsets)
                handleFocus(focusRequest, layout: newLayout)
            }
            .onChange(of: layout.isRotated) { _, _ in
                // The plan was turned (device rotated): the old offset means nothing any more.
                if focusRequest == nil { viewport = .fitted }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(layout.isRotated
                                ? "\(plan.floor.name) alaprajza, elforgatva: a bejárat a bal oldalon van"
                                : "\(plan.floor.name) alaprajza")
            .accessibilityHint("Két ujjal nagyíthatsz, koppintással kiválaszthatsz egy helyiséget. A Keresés lapon a helyiségek listája is elérhető.")
        }
    }

    // MARK: - Focus

    private func handleFocus(_ request: MapFocusRequest?, layout: PlanLayout) {
        guard let request, request.floor == plan.floor, layout.isUsable,
              let room = plan.rooms.first(where: { $0.id == request.roomID }) else { return }
        let target = layout.focus(on: room.frame, leavesRoomForSheet: request.leavesRoomForSheet)
        withAnimation(reduceMotion ? .easeInOut(duration: 0.25) : .spring(response: 0.65, dampingFraction: 0.86)) {
            viewport = target
        }
        onFocusHandled(request)
    }

    // MARK: - Gestures

    private func tapGesture(layout: PlanLayout) -> some Gesture {
        SpatialTapGesture(count: 2)
            .onEnded { value in
                handleDoubleTap(at: value.location, layout: layout)
            }
            .exclusively(before: SpatialTapGesture(count: 1).onEnded { value in
                handleTap(at: value.location, layout: layout)
            })
    }

    private func handleTap(at location: CGPoint, layout: PlanLayout) {
        let point = layout.planPoint(location, viewport)
        // A few points of tolerance make tiny rooms (19, 20, 30, 32 …) easier to hit.
        let tolerance = Double(6 / layout.scale(viewport))
        if let room = plan.room(at: point, tolerance: 0) ?? plan.room(at: point, tolerance: tolerance) {
            onSelectRoom(room)
        } else {
            onTapEmpty()
        }
    }

    private func handleDoubleTap(at location: CGPoint, layout: PlanLayout) {
        let target: MapViewport
        if viewport.zoom > 1.6 {
            target = .fitted
        } else {
            let newZoom = min(viewport.zoom * 2.5, MapViewport.maxZoom)
            target = layout.clamped(MapViewport(
                zoom: newZoom,
                offset: layout.offset(keeping: location, from: viewport, newZoom: newZoom)
            ))
        }
        withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
            viewport = target
        }
    }

    private func dragGesture(layout: PlanLayout) -> some Gesture {
        DragGesture(minimumDistance: 3)
            .onChanged { value in
                // While pinching, the pinch owns the viewport.
                guard pinchStart == nil else {
                    dragAnchor = nil
                    return
                }
                let anchor = dragAnchor ?? DragAnchor(viewport: viewport, translation: value.translation)
                if dragAnchor == nil { dragAnchor = anchor }
                var updated = viewport
                updated.offset = CGSize(
                    width: anchor.viewport.offset.width + value.translation.width - anchor.translation.width,
                    height: anchor.viewport.offset.height + value.translation.height - anchor.translation.height
                )
                viewport = updated
            }
            .onEnded { value in
                guard dragAnchor != nil else { return }
                dragAnchor = nil
                // Short glide in the direction of the flick.
                var glided = viewport
                glided.offset.width += value.velocity.width * 0.12
                glided.offset.height += value.velocity.height * 0.12
                withAnimation(.spring(response: 0.55, dampingFraction: 0.9)) {
                    viewport = layout.clamped(glided)
                }
            }
    }

    private func magnifyGesture(layout: PlanLayout) -> some Gesture {
        MagnifyGesture(minimumScaleDelta: 0.005)
            .onChanged { value in
                let start = pinchStart ?? viewport
                if pinchStart == nil {
                    pinchStart = start
                    dragAnchor = nil
                }
                let newZoom = min(max(start.zoom * value.magnification, MapViewport.minZoom), MapViewport.maxZoom)
                viewport = MapViewport(
                    zoom: newZoom,
                    offset: layout.offset(keeping: value.startLocation, from: start, newZoom: newZoom)
                )
            }
            .onEnded { _ in
                pinchStart = nil
                withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                    viewport = layout.clamped(viewport)
                }
            }
    }
}

/// The drawing itself. Conforms to `Animatable`, so animated viewport changes (focusing a
/// room, double tap, reset) are interpolated frame by frame and redrawn crisply.
struct PlanCanvas: View, Animatable {
    let plan: FloorPlan
    let layout: PlanLayout
    var zoom: CGFloat
    var offset: CGSize
    let highlightedRoomID: String?
    let scheme: ColorScheme
    let reduceMotion: Bool
    let overlay: RouteOverlay

    var animatableData: AnimatablePair<CGFloat, AnimatablePair<CGFloat, CGFloat>> {
        get { AnimatablePair(zoom, AnimatablePair(offset.width, offset.height)) }
        set {
            zoom = newValue.first
            offset = CGSize(width: newValue.second.first, height: newValue.second.second)
        }
    }

    var body: some View {
        let viewport = MapViewport(zoom: zoom, offset: offset)
        let renderer = FloorPlanRenderer(
            plan: plan,
            layout: layout,
            viewport: viewport,
            highlightedRoomID: highlightedRoomID,
            scheme: scheme,
            overlay: overlay
        )
        let highlightedRoom = highlightedRoomID.flatMap { id in plan.rooms.first { $0.id == id } }

        ZStack(alignment: .topLeading) {
            Canvas { context, size in
                renderer.draw(in: &context, size: size)
            }

            if let room = highlightedRoom {
                let rect = layout.viewRect(room.frame, viewport).insetBy(dx: -4, dy: -4)
                SelectionRing(
                    cornerRadius: min(6, max(1.5, 0.35 * layout.scale(viewport))) + 4,
                    reduceMotion: reduceMotion
                )
                .id(room.id)
                .frame(width: max(rect.width, 1), height: max(rect.height, 1))
                .position(x: rect.midX, y: rect.midY)
                .allowsHitTesting(false)
            }
        }
    }
}

/// Outline around the selected room. It rings out once when a room is selected (drawing
/// the eye to it) and then stays still.
struct SelectionRing: View {
    let cornerRadius: CGFloat
    let reduceMotion: Bool
    @State private var rang = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        ZStack {
            if !reduceMotion {
                shape
                    .stroke(Palette.highlight, lineWidth: 2)
                    .scaleEffect(rang ? 1.25 : 1)
                    .opacity(rang ? 0 : 0.8)
            }
            shape
                .stroke(Color(light: 0xFFFFFF, dark: 0x0E1115), lineWidth: 5)
            shape
                .stroke(Palette.highlight, lineWidth: 2.5)
        }
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeOut(duration: 0.8)) { rang = true }
        }
    }
}
