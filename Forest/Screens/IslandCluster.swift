import Foundation
import CoreGraphics

/// Where the islands sit on the Forest map at 1×: one tight group, like an archipelago.
///
/// The biggest island goes in the middle. Every other island, biggest first, is slid in from all
/// sides until it almost touches the ones already there, and takes the spot nearest the middle.
/// Spots that would line it up above or beside another island cost extra, so the group never
/// turns into rows or columns. The whole group is then made as large as the screen allows.
///
/// Islands are packed by their real outline (trees, ground, label), not by a box around them,
/// so a neighbour can tuck in beside a label. Nothing is random: the same forest on the same
/// screen always gets the same map.
enum IslandCluster {
    struct Spot: Sendable {
        var centre: CGPoint
        var width: CGFloat
    }

    /// One spot per island, in the order given. `labels` are the widths of the name pills under the islands.
    static func place(people: [Int], labels: [CGFloat], in area: CGRect) -> [Spot] {
        let W = Double(area.width), H = Double(area.height)
        guard W > 0, H > 0 else { return [] }
        let count = people.count
        guard count > 0 else { return [] }
        // Trees are the same size everywhere, so an island with a 3 × 3 grid is bigger than one with 2 × 2.
        let relative = people.map { pow(Double(cells($0)) / 2, 0.75) }
        let order = (0..<count).sorted { relative[$0] != relative[$1] ? relative[$0] > relative[$1] : $0 < $1 }

        var unit = W * 0.42
        var last: (at: [Point], widths: [Double], box: (x0: Double, y0: Double, x1: Double, y1: Double))?
        for _ in 0..<14 {
            let widths = relative.map { $0 * unit }
            let outlines = (0..<count).map { Outline(island: widths[$0], people: people[$0], label: Double($0 < labels.count ? labels[$0] : 80)) }
            let at = pack(outlines, widths: widths, order: order, W: W, H: H)
            var box = (x0: Double.infinity, y0: Double.infinity, x1: -Double.infinity, y1: -Double.infinity)
            for i in 0..<count {
                for p in outlines[i].points {
                    box.x0 = min(box.x0, at[i].x + p.x); box.x1 = max(box.x1, at[i].x + p.x)
                    box.y0 = min(box.y0, at[i].y + p.y); box.y1 = max(box.y1, at[i].y + p.y)
                }
            }
            last = (at, widths, box)
            let fit = min(W / (box.x1 - box.x0), H / (box.y1 - box.y0))
            if fit >= 1 || unit < 24 { break }
            unit *= min(fit, 0.97)
        }
        guard let last else { return [] }
        // The group sits in the middle of the map.
        let dx = (W - (last.box.x1 - last.box.x0)) / 2 - last.box.x0, dy = (H - (last.box.y1 - last.box.y0)) / 2 - last.box.y0
        return (0..<count).map {
            Spot(centre: CGPoint(x: Double(area.minX) + last.at[$0].x + dx, y: Double(area.minY) + last.at[$0].y + dy), width: last.widths[$0])
        }
    }

    /// The islands packed for the zoom the map opens at, with that zoom.
    ///
    /// Name labels stay the same size at every zoom, so a group packed for the zoomed-out view is held apart by
    /// its labels and has wide gaps once you zoom in. This packs it as it will be seen most: it finds the zoom at
    /// which the biggest island takes `opening` of the map's width, packs the islands in a map that much bigger
    /// (where the labels are small beside them), and brings the result back to 1×.
    static func arrange(people: [Int], labels: [CGFloat], in area: CGRect, opening: CGFloat, most: CGFloat) -> (spots: [Spot], zoom: CGFloat) {
        var spots = place(people: people, labels: labels, in: area)
        var zoom: CGFloat = 1
        for _ in 0..<2 {
            guard let widest = spots.map(\.width).max(), widest > 0 else { break }
            let next = min(max(area.width * opening / widest, 1), most)
            guard abs(next - zoom) > 0.03 else { break }
            zoom = next
            let big = CGRect(x: area.minX * zoom, y: area.minY * zoom, width: area.width * zoom, height: area.height * zoom)
            spots = place(people: people, labels: labels, in: big).map {
                Spot(centre: CGPoint(x: $0.centre.x / zoom, y: $0.centre.y / zoom), width: $0.width / zoom)
            }
        }
        return (spots, zoom)
    }

    // MARK: Packing

    private typealias Point = (x: Double, y: Double)

    /// The clear water kept between two islands.
    private static let gap = 10.0

    private static func cells(_ people: Int) -> Int { max(2, Int(Double(people).squareRoot().rounded(.up))) }

    /// For a pair of outlines, each edge direction of either one with how far apart the two are along it
    /// when both sit on the same spot. Worked out once per pair, so testing a position is a handful of
    /// multiplications instead of projecting every corner again.
    private struct Pair {
        /// Directions pointing out of the first outline: gap = (second − first) · n + d.
        var fromFirst: [(nx: Double, ny: Double, d: Double)]
        /// Directions pointing out of the second outline: gap = (first − second) · n + d.
        var fromSecond: [(nx: Double, ny: Double, d: Double)]

        init(_ a: Outline, _ b: Outline) {
            func along(_ from: Outline, _ to: Outline) -> [(nx: Double, ny: Double, d: Double)] {
                from.normals.map { n in
                    var far = -Double.infinity, near = Double.infinity
                    for p in from.points { far = max(far, p.x * n.x + p.y * n.y) }
                    for p in to.points { near = min(near, p.x * n.x + p.y * n.y) }
                    return (n.x, n.y, near - far)
                }
            }
            fromFirst = along(a, b)
            fromSecond = along(b, a)
        }

        /// True when the first outline at `here` and the second at `there` are at least `gap` apart
        /// measured straight out from one of their edges.
        func clear(_ here: Point, _ there: Point, by gap: Double) -> Bool {
            let dx = there.x - here.x, dy = there.y - here.y
            for e in fromFirst where dx * e.nx + dy * e.ny + e.d >= gap { return true }
            for e in fromSecond where -dx * e.nx - dy * e.ny + e.d >= gap { return true }
            return false
        }
    }

    /// Puts each outline down in `order`, the first at the origin.
    private static func pack(_ outlines: [Outline], widths: [Double], order: [Int], W: Double, H: Double) -> [Point] {
        var at = [Point](repeating: (0, 0), count: outlines.count)
        var placed: [Int] = []
        for i in order {
            guard !placed.isEmpty else { placed.append(i); continue }
            let pairs = placed.map { Pair(outlines[i], outlines[$0]) }
            var best: (cost: Double, at: Point)?
            // Every 5° for a forest of up to seven islands; every 10° beyond that, where the islands are small
            // and the work grows with the square of how many there are.
            let turns = outlines.count > 7 ? 36 : 72
            for (k, j) in placed.enumerated() {
                for step in 0..<turns {
                    let angle = (Double(step) * 360 / Double(turns) + 2.5) * .pi / 180
                    let ux = cos(angle), uy = sin(angle)
                    // Slide in along this direction until it is just clear of island j.
                    var near = 0.0, far = 600.0
                    for _ in 0..<12 {
                        let mid = (near + far) / 2
                        if pairs[k].clear((at[j].x + ux * mid, at[j].y + uy * mid), at[j], by: gap) { far = mid } else { near = mid }
                    }
                    let p: Point = (at[j].x + ux * far, at[j].y + uy * far)
                    var free = true
                    for (m, other) in placed.enumerated() where m != k && !pairs[m].clear(p, at[other], by: gap - 0.01) { free = false; break }
                    guard free else { continue }

                    // Near the middle, a little taller than wide because the screen is.
                    var cost = pow(p.x / W, 2) + pow(p.y / (W * 1.15), 2)
                    // Not straight above, below or beside another island.
                    for m in placed {
                        let size = (widths[i] + widths[m]) / 2
                        cost += 0.04 * max(0, 1 - abs(p.x - at[m].x) / (0.35 * size))
                        cost += 0.04 * max(0, 1 - abs(p.y - at[m].y) / (0.25 * size))
                    }
                    if best == nil || cost < best!.cost - 1e-9 { best = (cost, p) }
                }
            }
            if let best { at[i] = best.at }
            placed.append(i)
        }
        return at
    }

    /// The outline of one island cell around its centre: tree tops, the ground's corners, the label.
    private struct Outline {
        var points: [Point]
        /// Outward directions of the edges, used to test whether two outlines are apart.
        var normals: [Point]

        init(island w: Double, people: Int, label: Double) {
            let headroom = min(w / Double(2 * (IslandCluster.cells(people) + 1)) * 1.75, 110) * 0.95
            let h = headroom + w / 2 + 36                    // trees, ground and slab edge, then the 32 pt label tucked up 6
            let top = -h / 2, ground = top + headroom
            let half = label / 2, shoulder = max(half, w * 0.2)
            self.init(hullOf: [
                (-w * 0.34, top + headroom * 0.25), (w * 0.34, top + headroom * 0.25),
                (w / 2, ground + w / 4), (shoulder, ground + w / 2 + 6), (half, h / 2),
                (-half, h / 2), (-shoulder, ground + w / 2 + 6), (-w / 2, ground + w / 4),
            ])
        }

        /// Keeps only the corners on the outside, so the outline has no dents.
        private init(hullOf raw: [Point]) {
            let sorted = raw.sorted { $0.x != $1.x ? $0.x < $1.x : $0.y < $1.y }
            func cross(_ o: Point, _ a: Point, _ b: Point) -> Double { (a.x - o.x) * (b.y - o.y) - (a.y - o.y) * (b.x - o.x) }
            var lower: [Point] = [], upper: [Point] = []
            for p in sorted {
                while lower.count >= 2, cross(lower[lower.count - 2], lower[lower.count - 1], p) <= 0 { lower.removeLast() }
                lower.append(p)
            }
            for p in sorted.reversed() {
                while upper.count >= 2, cross(upper[upper.count - 2], upper[upper.count - 1], p) <= 0 { upper.removeLast() }
                upper.append(p)
            }
            let corners = Array(lower.dropLast() + upper.dropLast())
            points = corners
            // The corners run one way round, so (dy, −dx) of each edge points outward.
            normals = corners.indices.compactMap { k in
                let a = corners[k], b = corners[(k + 1) % corners.count]
                let nx = b.y - a.y, ny = -(b.x - a.x), length = hypot(nx, ny)
                return length < 1e-6 ? nil : (nx / length, ny / length)
            }
        }
    }
}
