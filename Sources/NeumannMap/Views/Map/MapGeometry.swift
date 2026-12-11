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
/// A wide plan (the ground floor) shown on a tall screen is turned a quarter turn clockwise,
/// so it fills the screen instead of being a thin strip. Only the *geometry* is turned: the
/// renderer still draws every label upright. Plan north then points to the right and the
/// entrance (south side) to the left.
///
///     oriented   = plan point turned (if needed), relative to `bounds`
///     viewPoint  = centre + offset + (oriented − contentSize / 2) · fitScale · zoom
struct PlanLayout {
    /// Area of the plan (in plan units, unturned) that is fitted into the view.
    let bounds: PlanRect
    /// `true` when the plan is drawn turned 90° clockwise.
    let isRotated: Bool
    /// Size of `bounds` after turning, in plan units.
    let contentSize: CGSize
    let viewSize: CGSize
    let insets: EdgeInsets
    /// Points per plan unit at zoom 1.
    let fitScale: CGFloat
    /// Centre of the unobstructed area (inside the insets), in view coordinates.
    let center: CGPoint
    let availableSize: CGSize

    /// Extra plan units added on the entrance side for the "Bejárat" arrow and label.
    static let markerMargin: Double = 6

    init(plan: FloorPlan, viewSize: CGSize, insets: EdgeInsets, allowsRotation: Bool = true) {
        let available = CGSize(
            width: max(1, viewSize.width - insets.leading - insets.trailing),
            height: max(1, viewSize.height - insets.top - insets.bottom)
        )
        let bounds = PlanRect(
            x: 0, y: 0,
            width: plan.size.width,
            height: plan.size.height + (plan.markers.isEmpty ? 0 : Self.markerMargin)
        )
        let upright = CGSize(width: bounds.width, height: bounds.height)
        let turned = CGSize(width: bounds.height, height: bounds.width)
        let uprightScale = min(available.width / upright.width, available.height / upright.height)
        let turnedScale = min(available.width / turned.width, available.height / turned.height)

        // Only wide plans on tall screens are turned, and only when it clearly helps.
        let rotate = allowsRotation
            && upright.width > upright.height
            && available.height > available.width
            && turnedScale > uprightScale * 1.15

        self.bounds = bounds
        self.isRotated = rotate
        self.contentSize = rotate ? turned : upright
        self.viewSize = viewSize
        self.insets = insets
        self.availableSize = available
        self.fitScale = max(0.01, rotate ? turnedScale : uprightScale)
        self.center = CGPoint(x: insets.leading + available.width / 2, y: insets.top + available.height / 2)
    }

    var isUsable: Bool { viewSize.width > 20 && viewSize.height > 20 }

    func scale(_ viewport: MapViewport) -> CGFloat {
        fitScale * viewport.zoom
    }

    // MARK: Orientation (plan units)

    /// Plan point → turned content coordinates.
    func oriented(_ point: PlanPoint) -> CGPoint {
        let x = CGFloat(point.x - bounds.x)
        let y = CGFloat(point.y - bounds.y)
        return isRotated ? CGPoint(x: CGFloat(bounds.height) - y, y: x) : CGPoint(x: x, y: y)
    }

    /// Turned content coordinates → plan point.
    func unoriented(_ point: CGPoint) -> PlanPoint {
        if isRotated {
            return PlanPoint(x: Double(point.y) + bounds.x, y: bounds.height - Double(point.x) + bounds.y)
        }
        return PlanPoint(x: Double(point.x) + bounds.x, y: Double(point.y) + bounds.y)
    }

    func orientedRect(_ rect: PlanRect) -> CGRect {
        let a = oriented(PlanPoint(x: rect.minX, y: rect.minY))
        let b = oriented(PlanPoint(x: rect.maxX, y: rect.maxY))
        return CGRect(x: min(a.x, b.x), y: min(a.y, b.y), width: abs(a.x - b.x), height: abs(a.y - b.y))
    }

    /// A direction given in plan units, turned like the plan.
    func orientedVector(dx: CGFloat, dy: CGFloat) -> CGVector {
        isRotated ? CGVector(dx: -dy, dy: dx) : CGVector(dx: dx, dy: dy)
    }

    // MARK: View conversion

    func viewPoint(_ point: PlanPoint, _ viewport: MapViewport) -> CGPoint {
        let s = scale(viewport)
        let p = oriented(point)
        return CGPoint(
            x: center.x + viewport.offset.width + (p.x - contentSize.width / 2) * s,
            y: center.y + viewport.offset.height + (p.y - contentSize.height / 2) * s
        )
    }

    func viewRect(_ rect: PlanRect, _ viewport: MapViewport) -> CGRect {
        let s = scale(viewport)
        let r = orientedRect(rect)
        return CGRect(
            x: center.x + viewport.offset.width + (r.minX - contentSize.width / 2) * s,
            y: center.y + viewport.offset.height + (r.minY - contentSize.height / 2) * s,
            width: r.width * s,
            height: r.height * s
        )
    }

    func planPoint(_ point: CGPoint, _ viewport: MapViewport) -> PlanPoint {
        let s = scale(viewport)
        return unoriented(CGPoint(
            x: (point.x - center.x - viewport.offset.width) / s + contentSize.width / 2,
            y: (point.y - center.y - viewport.offset.height) / s + contentSize.height / 2
        ))
    }

    /// Offset that keeps the plan point currently under `anchor` under it after zooming to `newZoom`.
    func offset(keeping anchor: CGPoint, from viewport: MapViewport, newZoom: CGFloat) -> CGSize {
        let p = oriented(planPoint(anchor, viewport))
        let s = fitScale * newZoom
        return CGSize(
            width: anchor.x - center.x - (p.x - contentSize.width / 2) * s,
            height: anchor.y - center.y - (p.y - contentSize.height / 2) * s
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
        let slackX = max(0, (contentSize.width * s - availableSize.width) / 2) + availableSize.width * 0.2
        let slackY = max(0, (contentSize.height * s - availableSize.height) / 2) + availableSize.height * 0.2
        result.offset.width = min(max(result.offset.width, -slackX), slackX)
        result.offset.height = min(max(result.offset.height, -slackY), slackY)
        return result
    }

    /// Viewport that shows `rect` comfortably large. With `leavesRoomForSheet` the room is
    /// placed in the upper part of the screen, above a medium-height sheet.
    func focus(on rect: PlanRect, leavesRoomForSheet: Bool) -> MapViewport {
        let r = orientedRect(rect)
        let targetHeightFraction: CGFloat = leavesRoomForSheet ? 0.22 : 0.4
        let zoomForWidth = availableSize.width * 0.55 / (r.width * fitScale)
        let zoomForHeight = availableSize.height * targetHeightFraction / (r.height * fitScale)
        let zoom = min(max(min(zoomForWidth, zoomForHeight), 1.5), MapViewport.maxZoom * 0.8)
        let s = fitScale * zoom

        let target = CGPoint(
            x: center.x,
            y: leavesRoomForSheet ? insets.top + availableSize.height * 0.24 : center.y
        )
        let offset = CGSize(
            width: target.x - center.x - (r.midX - contentSize.width / 2) * s,
            height: target.y - center.y - (r.midY - contentSize.height / 2) * s
        )
        return MapViewport(zoom: zoom, offset: offset)
    }
}
