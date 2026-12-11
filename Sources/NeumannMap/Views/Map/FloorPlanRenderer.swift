import SwiftUI
import NeumannCore

/// Draws one floor into a `Canvas` graphics context.
///
/// Everything is drawn in *view* coordinates (rather than scaling a pre-drawn picture), so
/// shapes and text stay sharp at every zoom level, labels stay upright when the plan is
/// turned, and each label can choose a legible size.
struct FloorPlanRenderer {
    let plan: FloorPlan
    let layout: PlanLayout
    let viewport: MapViewport
    let highlightedRoomID: String?
    let scheme: ColorScheme
    var overlay = RouteOverlay()

    func draw(in context: inout GraphicsContext, size: CGSize) {
        let s = layout.scale(viewport)
        let visible = CGRect(origin: .zero, size: size).insetBy(dx: -40, dy: -40)

        drawFootprint(in: &context, scale: s)
        drawRooms(in: &context, scale: s, visible: visible)
        drawLabels(in: &context, scale: s, visible: visible)
        drawMarkers(in: &context, scale: s)
        drawRoute(in: &context)
    }

    // MARK: - Route

    private func drawRoute(in context: inout GraphicsContext) {
        let casing = Color(light: 0xFFFFFF, dark: 0x0E1115)
        for line in overlay.lines where line.count > 1 {
            var path = Path()
            path.addLines(line.map { layout.viewPoint($0, viewport) })
            context.stroke(path, with: .color(casing),
                           style: StrokeStyle(lineWidth: 8, lineCap: .round, lineJoin: .round))
            context.stroke(path, with: .color(Palette.highlight),
                           style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
        }

        func dot(_ point: PlanPoint, radius: CGFloat, color: Color) {
            let c = layout.viewPoint(point, viewport)
            let circle = Path(ellipseIn: CGRect(x: c.x - radius, y: c.y - radius,
                                                width: radius * 2, height: radius * 2))
            context.fill(circle, with: .color(color))
            context.stroke(circle, with: .color(casing), lineWidth: 3)
        }
        if let goal = overlay.goal {
            dot(goal, radius: 9, color: Palette.highlight)
        }
        if let here = overlay.here {
            dot(here, radius: 8, color: Palette.accent)
        }
    }

    // MARK: - Building footprint (corridors)

    private func drawFootprint(in context: inout GraphicsContext, scale s: CGFloat) {
        let radius = min(10, max(2, 0.6 * s))
        var footprint = Path()
        for corridor in plan.corridors {
            footprint.addRoundedRect(
                in: layout.viewRect(corridor, viewport),
                cornerSize: CGSize(width: radius, height: radius),
                style: .continuous
            )
        }
        if scheme == .light {
            context.drawLayer { layer in
                layer.addFilter(.shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 2))
                layer.fill(footprint, with: .color(Palette.footprint(scheme)))
            }
        } else {
            context.fill(footprint, with: .color(Palette.footprint(scheme)))
        }
        context.stroke(footprint, with: .color(Palette.footprintStroke(scheme)), lineWidth: 1)
    }

    // MARK: - Rooms

    private func drawRooms(in context: inout GraphicsContext, scale s: CGFloat, visible: CGRect) {
        let gap = min(2, max(0.75, 0.18 * s))
        let radius = min(6, max(1.5, 0.35 * s))
        let isSomethingHighlighted = highlightedRoomID != nil

        for room in plan.rooms {
            let rect = layout.viewRect(room.frame, viewport).insetBy(dx: gap / 2, dy: gap / 2)
            guard rect.width > 0.5, rect.height > 0.5, rect.intersects(visible) else { continue }
            let path = Path(roundedRect: rect, cornerRadius: radius, style: .continuous)
            let category = room.kind.category
            let fill = category.fill(for: scheme)
            let ink = category.ink(for: scheme)

            switch room.kind {
            case .void:
                // Unlabelled void / light well on the upper floors: hatched, dashed outline.
                context.fill(path, with: .color(fill.opacity(0.35)))
                drawHatch(in: rect, clippedTo: path, context: &context,
                          color: ink.opacity(0.14), spacing: max(6, 0.9 * s))
                context.stroke(path, with: .color(ink.opacity(0.25)),
                               style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                continue
            case .unlabeled:
                // Boxes without a label on the paper plan: present, but quiet.
                context.fill(path, with: .color(fill.opacity(scheme == .dark ? 0.7 : 0.8)))
                context.stroke(path, with: .color(Palette.roomStroke(scheme)), lineWidth: 0.5)
                continue
            default:
                break
            }

            let isHighlighted = room.id == highlightedRoomID
            let opacity: Double = (isSomethingHighlighted && !isHighlighted) ? 0.55 : 1
            context.fill(path, with: .color(fill.opacity(opacity)))
            if room.kind == .stairs {
                drawSteps(in: rect, clippedTo: path, context: &context, color: ink.opacity(0.22 * opacity), scale: s)
            }
            context.stroke(path, with: .color(Palette.roomStroke(scheme)), lineWidth: 0.75)
        }
    }

    private func drawHatch(in rect: CGRect, clippedTo path: Path, context: inout GraphicsContext,
                           color: Color, spacing: CGFloat) {
        var hatch = Path()
        var x = rect.minX - rect.height
        while x < rect.maxX {
            hatch.move(to: CGPoint(x: x, y: rect.maxY))
            hatch.addLine(to: CGPoint(x: x + rect.height, y: rect.minY))
            x += spacing
        }
        context.drawLayer { layer in
            layer.clip(to: path)
            layer.stroke(hatch, with: .color(color), lineWidth: 1)
        }
    }

    /// Treads across the long side, so a staircase reads as one without a label.
    private func drawSteps(in rect: CGRect, clippedTo path: Path, context: inout GraphicsContext,
                           color: Color, scale s: CGFloat) {
        let spacing = max(3, 0.55 * s)
        var steps = Path()
        if rect.height >= rect.width {
            var y = rect.minY + spacing
            while y < rect.maxY {
                steps.move(to: CGPoint(x: rect.minX, y: y))
                steps.addLine(to: CGPoint(x: rect.maxX, y: y))
                y += spacing
            }
        } else {
            var x = rect.minX + spacing
            while x < rect.maxX {
                steps.move(to: CGPoint(x: x, y: rect.minY))
                steps.addLine(to: CGPoint(x: x, y: rect.maxY))
                x += spacing
            }
        }
        context.drawLayer { layer in
            layer.clip(to: path)
            layer.stroke(steps, with: .color(color), lineWidth: 1)
        }
    }

    // MARK: - Labels

    private func drawLabels(in context: inout GraphicsContext, scale s: CGFloat, visible: CGRect) {
        // Preferred size grows with zoom but stays within a legible range.
        let preferred = min(17, max(9, 4 + 1.2 * s))

        for room in plan.rooms where room.isSelectable {
            let rect = layout.viewRect(room.frame, viewport).insetBy(dx: 2.5, dy: 2)
            guard rect.width > 8, rect.height > 7, rect.intersects(visible) else { continue }
            let ink = room.kind.category.ink(for: scheme)
            let isTall = rect.height > rect.width * 1.5

            // 1. Upright text at a comfortable size.
            // 2. Tall strips (stairs, locker rows): text along the strip, like on the paper plan.
            // 3. Upright text down to the smallest size.
            // 4. Nothing fits: the room type's symbol, so no box is left blank.
            if let label = LabelFitter.fit(room: room, in: rect.size, preferredSize: preferred,
                                           minimumSize: 8.5, context: context, color: ink) {
                draw(label, at: rect, vertical: false, in: &context)
            } else if isTall, let label = LabelFitter.fit(room: room, in: CGSize(width: rect.height, height: rect.width),
                                                          preferredSize: preferred, minimumSize: 7,
                                                          context: context, color: ink) {
                draw(label, at: rect, vertical: true, in: &context)
            } else if let label = LabelFitter.fit(room: room, in: rect.size, preferredSize: 8.5,
                                                  minimumSize: 7, context: context, color: ink) {
                draw(label, at: rect, vertical: false, in: &context)
            } else if min(rect.width, rect.height) >= 9 {
                let symbolSize = min(14, min(rect.width, rect.height) * 0.7)
                var symbol = context.resolve(
                    Text(Image(systemName: room.kind.symbolName)).font(.system(size: symbolSize, weight: .medium))
                )
                symbol.shading = .color(ink.opacity(0.85))
                context.draw(symbol, at: CGPoint(x: rect.midX, y: rect.midY), anchor: .center)
            }
        }
    }

    private func draw(_ label: LabelFitter.FittedLabel, at rect: CGRect, vertical: Bool,
                      in context: inout GraphicsContext) {
        var layer = context
        layer.translateBy(x: rect.midX, y: rect.midY)
        if vertical {
            layer.rotate(by: .degrees(-90))
        }
        label.draw(in: &layer)
    }

    // MARK: - Markers

    private func drawMarkers(in context: inout GraphicsContext, scale s: CGFloat) {
        for marker in plan.markers {
            switch marker.kind {
            case .entrance:
                // The entrance arrow points into the building (plan north), turned with the plan.
                let tip = layout.viewPoint(marker.position, viewport)
                let d = layout.orientedVector(dx: 0, dy: -1)
                let normal = CGVector(dx: -d.dy, dy: d.dx)
                let size = min(12, max(6, 1.3 * s))
                let base = CGPoint(x: tip.x - d.dx * size * 1.3, y: tip.y - d.dy * size * 1.3)

                var arrow = Path()
                arrow.move(to: CGPoint(x: tip.x - d.dx, y: tip.y - d.dy))
                arrow.addLine(to: CGPoint(x: base.x + normal.dx * size * 0.75, y: base.y + normal.dy * size * 0.75))
                arrow.addLine(to: CGPoint(x: base.x - normal.dx * size * 0.75, y: base.y - normal.dy * size * 0.75))
                arrow.closeSubpath()
                context.fill(arrow, with: .color(Palette.accent))

                let fontSize = min(15, max(11, 4 + 1.0 * s))
                var text = context.resolve(
                    Text(marker.label).font(.system(size: fontSize, weight: .semibold))
                )
                text.shading = .color(Palette.accent)
                let gap: CGFloat = 4
                let anchorPoint = CGPoint(x: base.x - d.dx * gap, y: base.y - d.dy * gap)
                let anchor: UnitPoint
                if abs(d.dx) > abs(d.dy) {
                    anchor = d.dx > 0 ? .trailing : .leading
                } else {
                    anchor = d.dy < 0 ? .top : .bottom
                }
                context.draw(text, at: anchorPoint, anchor: anchor)
            }
        }
    }
}

/// Chooses the largest label layout (number + name, number only, one or two lines) that fits a box.
enum LabelFitter {
    struct Line {
        let text: GraphicsContext.ResolvedText
        let size: CGSize
    }

    struct FittedLabel {
        let lines: [Line]
        let spacing: CGFloat

        func draw(in context: inout GraphicsContext) {
            let total = lines.reduce(0) { $0 + $1.size.height } + spacing * CGFloat(max(0, lines.count - 1))
            var y = -total / 2
            for line in lines {
                context.draw(line.text, at: CGPoint(x: 0, y: y + line.size.height / 2), anchor: .center)
                y += line.size.height + spacing
            }
        }
    }

    private struct Candidate {
        /// (text, relative font size, weight)
        let lines: [(String, CGFloat, Font.Weight)]
    }

    static func fit(room: Room, in box: CGSize, preferredSize: CGFloat, minimumSize: CGFloat,
                    context: GraphicsContext, color: Color) -> FittedLabel? {
        let primary = room.mapPrimaryLabel
        let secondary = room.mapSecondaryLabel
        let hasNumber = room.number != nil
        let primaryWeight: Font.Weight = .semibold

        var full: [Candidate] = []
        var reduced: [Candidate] = []

        if let secondary {
            full.append(Candidate(lines: [(primary, 1, primaryWeight), (secondary, 0.76, .regular)]))
            if let parts = splitInTwo(secondary) {
                full.append(Candidate(lines: [(primary, 1, primaryWeight), (parts.0, 0.76, .regular), (parts.1, 0.76, .regular)]))
            }
            reduced.append(Candidate(lines: [(primary, 1, primaryWeight)]))
        } else {
            full.append(Candidate(lines: [(primary, hasNumber ? 1 : 0.84, hasNumber ? primaryWeight : .medium)]))
            if let parts = splitInTwo(primary) {
                full.append(Candidate(lines: [(parts.0, 0.84, .medium), (parts.1, 0.84, .medium)]))
            }
        }

        // Measure every distinct line once at a reference size; text width scales ~linearly.
        let referenceSize: CGFloat = 10
        let unconstrained = CGSize(width: 10_000, height: 10_000)
        var cache: [String: CGSize] = [:]
        func measure(_ text: String, _ weight: Font.Weight) -> CGSize {
            let key = "\(weight == .semibold ? "s" : weight == .medium ? "m" : "r")|\(text)"
            if let cached = cache[key] { return cached }
            let resolved = context.resolve(Text(text).font(.system(size: referenceSize, weight: weight)))
            let measured = resolved.measure(in: unconstrained)
            cache[key] = measured
            return measured
        }

        var sizes: [CGFloat] = []
        var size = max(preferredSize, minimumSize)
        while size >= minimumSize {
            sizes.append(size)
            size *= 0.9
        }

        for group in [full, reduced] {
            for fontSize in sizes {
                for candidate in group {
                    var width: CGFloat = 0
                    var height: CGFloat = 0
                    for (text, relative, weight) in candidate.lines {
                        let m = measure(text, weight)
                        let factor = fontSize * relative / referenceSize
                        width = max(width, m.width * factor)
                        height += m.height * factor
                    }
                    let spacing = fontSize * 0.04
                    height += spacing * CGFloat(candidate.lines.count - 1)
                    // Secondary lines may not shrink below the minimum either.
                    let smallest = candidate.lines.map { fontSize * $0.1 }.min() ?? fontSize
                    guard smallest >= minimumSize * 0.8 else { continue }
                    // Small safety margin because the linear width scaling is approximate.
                    if width * 1.05 <= box.width, height <= box.height {
                        let lines = candidate.lines.map { entry -> Line in
                            let (text, relative, weight) = entry
                            let lineSize = max(6, fontSize * relative)
                            var resolved = context.resolve(
                                Text(text).font(.system(size: lineSize, weight: weight))
                            )
                            resolved.shading = .color(color)
                            let measured = resolved.measure(in: unconstrained)
                            return Line(text: resolved, size: measured)
                        }
                        return FittedLabel(lines: lines, spacing: spacing)
                    }
                }
            }
        }
        return nil
    }

    /// Splits "Igazgatóhelyettesi szoba" → ("Igazgatóhelyettesi", "szoba") at the space (or
    /// hyphen) closest to the middle. Returns nil for single words.
    static func splitInTwo(_ text: String) -> (String, String)? {
        let characters = Array(text)
        let middle = characters.count / 2
        var best: Int?
        for (index, character) in characters.enumerated() where character == " " || character == "-" || character == "/" {
            if best == nil || abs(index - middle) < abs(best! - middle) {
                best = index
            }
        }
        guard let split = best else { return nil }
        let keepSeparator = characters[split] != " "
        let first = String(characters[..<(keepSeparator ? split + 1 : split)])
        let second = String(characters[(split + 1)...])
        guard !first.isEmpty, !second.isEmpty else { return nil }
        return (first, second)
    }
}
