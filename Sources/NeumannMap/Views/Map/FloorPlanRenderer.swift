import SwiftUI
import NeumannCore

/// Draws one floor into a `Canvas` graphics context.
///
/// Everything is drawn in *view* coordinates (rather than scaling a pre-drawn picture), so
/// shapes and text stay razor sharp at every zoom level and labels can choose a legible size.
struct FloorPlanRenderer {
    let plan: FloorPlan
    let layout: PlanLayout
    let viewport: MapViewport
    let highlightedRoomID: String?
    let scheme: ColorScheme

    func draw(in context: inout GraphicsContext, size: CGSize) {
        let s = layout.scale(viewport)
        let visible = CGRect(origin: .zero, size: size).insetBy(dx: -40, dy: -40)

        drawFootprint(in: &context, scale: s)
        drawRooms(in: &context, scale: s, visible: visible)
        drawLabels(in: &context, scale: s, visible: visible)
        drawMarkers(in: &context, scale: s)
    }

    // MARK: - Building footprint (corridors)

    private func drawFootprint(in context: inout GraphicsContext, scale s: CGFloat) {
        let radius = min(12, max(3, 0.8 * s))
        var footprint = Path()
        for corridor in plan.corridors {
            footprint.addRoundedRect(
                in: layout.viewRect(corridor, viewport),
                cornerSize: CGSize(width: radius, height: radius),
                style: .continuous
            )
        }
        let shadowOpacity = scheme == .dark ? 0.45 : 0.14
        context.drawLayer { layer in
            layer.addFilter(.shadow(color: Color.black.opacity(shadowOpacity), radius: 16, x: 0, y: 8))
            layer.fill(footprint, with: .color(Palette.corridor(scheme)))
        }
        context.stroke(footprint, with: .color(Palette.corridorStroke(scheme)), lineWidth: 1)
    }

    // MARK: - Rooms

    private func drawRooms(in context: inout GraphicsContext, scale s: CGFloat, visible: CGRect) {
        let gap = min(2.2, max(0.8, 0.2 * s))
        let radius = min(8, max(1.5, 0.45 * s))
        let isSomethingHighlighted = highlightedRoomID != nil

        for room in plan.rooms {
            let rect = layout.viewRect(room.frame, viewport).insetBy(dx: gap / 2, dy: gap / 2)
            guard rect.width > 0.5, rect.height > 0.5, rect.intersects(visible) else { continue }
            let path = Path(roundedRect: rect, cornerRadius: radius, style: .continuous)
            let fill = room.kind.fill(for: scheme)

            if room.kind == .void {
                // Unlabelled void/light well on the upper floors: hatched, dashed outline.
                context.fill(path, with: .color(fill.opacity(0.30)))
                drawHatch(in: rect, clippedTo: path, context: &context,
                          color: fill.opacity(0.55), spacing: max(7, 1.1 * s))
                context.stroke(path, with: .color(fill.opacity(0.9)),
                               style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                continue
            }

            let isHighlighted = room.id == highlightedRoomID
            let opacity: Double = (isSomethingHighlighted && !isHighlighted) ? 0.62 : 1
            context.fill(path, with: .color(fill.opacity(opacity)))

            if room.kind != .unlabeled {
                // Gentle top sheen so the blocks read as tiles rather than flat boxes.
                context.fill(path, with: .linearGradient(
                    Gradient(colors: [Color.white.opacity(scheme == .dark ? 0.06 : 0.16), Color.white.opacity(0)]),
                    startPoint: CGPoint(x: rect.midX, y: rect.minY),
                    endPoint: CGPoint(x: rect.midX, y: rect.maxY)
                ))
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

    // MARK: - Labels

    private func drawLabels(in context: inout GraphicsContext, scale s: CGFloat, visible: CGRect) {
        // Preferred size grows with zoom but stays within a legible range.
        let preferred = min(18, max(9, 5 + 1.25 * s))

        for room in plan.rooms where room.isSelectable {
            let rect = layout.viewRect(room.frame, viewport).insetBy(dx: 3, dy: 2)
            guard rect.width > 10, rect.height > 8, rect.intersects(visible) else { continue }

            // Tall, narrow rooms (stairs, locker strips) get vertical text, like on the paper plan.
            let vertical = rect.height > rect.width * 1.8
            let box = vertical ? CGSize(width: rect.height, height: rect.width) : rect.size
            let color = room.kind.labelColor(for: scheme)

            guard let label = LabelFitter.fit(room: room, in: box, preferredSize: preferred, context: context, color: color) else {
                continue
            }
            var layer = context
            layer.translateBy(x: rect.midX, y: rect.midY)
            if vertical {
                layer.rotate(by: .degrees(-90))
            }
            label.draw(in: &layer)
        }
    }

    // MARK: - Markers

    private func drawMarkers(in context: inout GraphicsContext, scale s: CGFloat) {
        for marker in plan.markers {
            switch marker.kind {
            case .entrance:
                let tip = layout.viewPoint(marker.position, viewport)
                let size = min(14, max(7, 1.5 * s))
                var arrow = Path()
                arrow.move(to: CGPoint(x: tip.x, y: tip.y + 1))
                arrow.addLine(to: CGPoint(x: tip.x - size * 0.75, y: tip.y + size * 1.25))
                arrow.addLine(to: CGPoint(x: tip.x + size * 0.75, y: tip.y + size * 1.25))
                arrow.closeSubpath()
                context.fill(arrow, with: .color(Palette.accent))

                let fontSize = min(15, max(10, 4 + 1.1 * s))
                var text = context.resolve(
                    Text(marker.label).font(.system(size: fontSize, weight: .bold, design: .rounded))
                )
                text.shading = .color(scheme == .dark ? Palette.accentSecondary : Palette.accent)
                context.draw(text, at: CGPoint(x: tip.x, y: tip.y + size * 1.25 + 2), anchor: .top)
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

    static func fit(room: Room, in box: CGSize, preferredSize: CGFloat,
                    context: GraphicsContext, color: Color) -> FittedLabel? {
        let primary = room.mapPrimaryLabel
        let secondary = room.mapSecondaryLabel
        let hasNumber = room.number != nil
        let primaryWeight: Font.Weight = hasNumber ? .bold : .semibold

        var full: [Candidate] = []
        var reduced: [Candidate] = []

        if let secondary {
            full.append(Candidate(lines: [(primary, 1, primaryWeight), (secondary, 0.72, .medium)]))
            if let parts = splitInTwo(secondary) {
                full.append(Candidate(lines: [(primary, 1, primaryWeight), (parts.0, 0.72, .medium), (parts.1, 0.72, .medium)]))
            }
            reduced.append(Candidate(lines: [(primary, 1, primaryWeight)]))
        } else {
            full.append(Candidate(lines: [(primary, hasNumber ? 1 : 0.82, primaryWeight)]))
            if let parts = splitInTwo(primary) {
                full.append(Candidate(lines: [(parts.0, 0.82, primaryWeight), (parts.1, 0.82, primaryWeight)]))
            }
        }

        // Measure every distinct line once at a reference size; text width scales ~linearly.
        let referenceSize: CGFloat = 10
        let unconstrained = CGSize(width: 10_000, height: 10_000)
        var cache: [String: CGSize] = [:]
        func measure(_ text: String, _ weight: Font.Weight) -> CGSize {
            let key = "\(weight == .bold ? "b" : weight == .semibold ? "s" : "m")|\(text)"
            if let cached = cache[key] { return cached }
            let resolved = context.resolve(Text(text).font(.system(size: referenceSize, weight: weight, design: .rounded)))
            let measured = resolved.measure(in: unconstrained)
            cache[key] = measured
            return measured
        }

        var sizes: [CGFloat] = []
        var size = preferredSize
        while size >= 7 {
            sizes.append(size)
            size *= 0.88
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
                    let spacing = fontSize * 0.05
                    height += spacing * CGFloat(candidate.lines.count - 1)
                    // Small safety margin because the linear width scaling is approximate.
                    if width * 1.04 <= box.width, height <= box.height {
                        let lines = candidate.lines.map { entry -> Line in
                            let (text, relative, weight) = entry
                            let lineSize = max(6, fontSize * relative)
                            var resolved = context.resolve(
                                Text(text).font(.system(size: lineSize, weight: weight, design: .rounded))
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
