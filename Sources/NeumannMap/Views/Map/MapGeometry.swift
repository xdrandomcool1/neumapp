import SwiftUI
import NeumannCore

/// User-controlled zoom and pan of the map.
/// `zoom == 1` and `offset == .zero` means "whole floor fitted into the screen".
struct MapViewport: Equatable {
    var zoom: CGFloat = 1
    var offset: CGSize = .zero

    static let minZoom: CGFloat = 0.75
    static let maxZoom: CGFloat = 10

    static let fitted = MapViewport()

    var isFitted: Bool { abs(zoom - 1) < 0.01 && abs(offset.width) < 1 && abs(offset.height) < 1 }

    /// Zoom around the centre of the visible area (used by the +/− buttons).
    func zoomed(by factor: CGFloat) -> MapViewport {
        let newZoom = min(max(zoom * factor, 1), Self.maxZoom)
        let ratio = newZoom / zoom
        return MapViewport(
            zoom: newZoom,
            offset: CGSize(width: offset.width * ratio, height: offset.height * ratio)
        )
    }
}

/// Converts between plan units and view points for a given view size and viewport.
///
///     viewPoint = centre + offset + (planPoint − planCentre) · fitScale · zoom
struct PlanLayout {
    let planSize: CGSize
    let viewSize: CGSize
    let insets: EdgeInsets
    /// Points per plan unit at zoom 1.
    let fitScale: CGFloat
    /// Centre of the unobstructed area (inside the insets), in view coordinates.
    let center: CGPoint
    let availableSize: CGSize

    init(plan: FloorPlan, viewSize: CGSize, insets: EdgeInsets) {
        let available = CGSize(
            width: max(1, viewSize.width - insets.leading - insets.trailing),
            height: max(1, viewSize.height - insets.top - insets.bottom)
        )
        let planSize = CGSize(width: plan.size.width, height: plan.size.height)
        self.planSize = planSize
        self.viewSize = viewSize
        self.insets = insets
        self.availableSize = available
        self.fitScale = max(0.01, min(available.width / planSize.width, available.height / planSize.height))
        self.center = CGPoint(x: insets.leading + available.width / 2, y: insets.top + available.height / 2)
    }

    var isUsable: Bool { viewSize.width > 20 && viewSize.height > 20 }

    func scale(_ viewport: MapViewport) -> CGFloat {
        fitScale * viewport.zoom
    }

    func viewPoint(_ point: PlanPoint, _ viewport: MapViewport) -> CGPoint {
        let s = scale(viewport)
        return CGPoint(
            x: center.x + viewport.offset.width + (CGFloat(point.x) - planSize.width / 2) * s,
            y: center.y + viewport.offset.height + (CGFloat(point.y) - planSize.height / 2) * s
        )
    }

    func viewRect(_ rect: PlanRect, _ viewport: MapViewport) -> CGRect {
        let s = scale(viewport)
        let origin = viewPoint(PlanPoint(x: rect.x, y: rect.y), viewport)
        return CGRect(x: origin.x, y: origin.y, width: CGFloat(rect.width) * s, height: CGFloat(rect.height) * s)
    }

    func planPoint(_ point: CGPoint, _ viewport: MapViewport) -> PlanPoint {
        let s = scale(viewport)
        return PlanPoint(
            x: Double((point.x - center.x - viewport.offset.width) / s + planSize.width / 2),
            y: Double((point.y - center.y - viewport.offset.height) / s + planSize.height / 2)
        )
    }

    /// Offset that keeps the plan point currently under `anchor` under it after zooming to `newZoom`.
    func offset(keeping anchor: CGPoint, from viewport: MapViewport, newZoom: CGFloat) -> CGSize {
        let p = planPoint(anchor, viewport)
        let s = fitScale * newZoom
        return CGSize(
            width: anchor.x - center.x - (CGFloat(p.x) - planSize.width / 2) * s,
            height: anchor.y - center.y - (CGFloat(p.y) - planSize.height / 2) * s
        )
    }

    /// Keeps zoom within limits and the plan from being dragged completely off-screen.
    func clamped(_ viewport: MapViewport) -> MapViewport {
        var result = viewport
        result.zoom = min(max(viewport.zoom, 1), MapViewport.maxZoom)
        if result.zoom != viewport.zoom {
            // Zoom back around the visible centre.
            let ratio = result.zoom / viewport.zoom
            result.offset = CGSize(width: viewport.offset.width * ratio, height: viewport.offset.height * ratio)
        }
        let s = scale(result)
        let slackX = max(0, (planSize.width * s - availableSize.width) / 2) + availableSize.width * 0.2
        let slackY = max(0, (planSize.height * s - availableSize.height) / 2) + availableSize.height * 0.2
        result.offset.width = min(max(result.offset.width, -slackX), slackX)
        result.offset.height = min(max(result.offset.height, -slackY), slackY)
        return result
    }

    /// Viewport that shows `rect` comfortably large. With `leavesRoomForSheet` the room is
    /// placed in the upper part of the screen, above a medium-height sheet.
    func focus(on rect: PlanRect, leavesRoomForSheet: Bool) -> MapViewport {
        let targetHeightFraction: CGFloat = leavesRoomForSheet ? 0.22 : 0.4
        let zoomForWidth = availableSize.width * 0.55 / (CGFloat(rect.width) * fitScale)
        let zoomForHeight = availableSize.height * targetHeightFraction / (CGFloat(rect.height) * fitScale)
        let zoom = min(max(min(zoomForWidth, zoomForHeight), 1.5), MapViewport.maxZoom * 0.8)
        let s = fitScale * zoom

        let target = CGPoint(
            x: center.x,
            y: leavesRoomForSheet ? insets.top + availableSize.height * 0.24 : center.y
        )
        let offset = CGSize(
            width: target.x - center.x - (CGFloat(rect.midX) - planSize.width / 2) * s,
            height: target.y - center.y - (CGFloat(rect.midY) - planSize.height / 2) * s
        )
        return MapViewport(zoom: zoom, offset: offset)
    }
}
