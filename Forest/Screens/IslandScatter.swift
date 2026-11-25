import Foundation
import CoreGraphics

/// Where the islands sit on the Forest map at 1×: a scatter, with no rows, columns or other shape.
///
/// A phone is narrow, so any tidy way of packing islands turns into two columns, a zigzag or a "<".
/// Instead this makes many candidate scatters, lets the islands in each push apart until none overlap,
/// scores every candidate, and keeps the best. The score rewards islands that are spread along both the
/// top edge and the side edge (no stacks), that no line or curve runs through, that do not simply
/// alternate left and right, and whose weight sits near the middle.
///
/// Nothing is random: the same forest on the same screen always gets the same map.
enum IslandScatter {
    struct Spot {
        var centre: CGPoint
        var width: CGFloat
    }

    /// One spot per island, in the order given, plus a last, small one for "New island".
    static func place(people: [Int], in area: CGRect) -> [Spot] {
        let count = people.count + 1
        let W = Double(area.width), H = Double(area.height)
        // Trees are the same size everywhere, so an island with a 3 × 3 grid is bigger than one with 2 × 2.
        let relative: [Double] = people.map { pow(Double(max(2, Int(Double($0).squareRoot().rounded(.up)))) / 2, 0.75) } + [0.5]

        var unit = min(W * 0.3, H * 0.24)
        var fallback: (overlap: Double, at: [(x: Double, y: Double)], widths: [Double])?
        for _ in 0..<40 {
            let widths = relative.map { $0 * unit }
            // Each island claims an oval: its width across, and its trees, slab and label down.
            let rx = widths.map { $0 * 0.54 }, ry = widths.map { ($0 * 0.86 + 36) * 0.5 }
            // Islands should cover well under half the map, or there is no room to scatter them.
            let cover = zip(rx, ry).reduce(0) { $0 + $1.0 * $1.1 * .pi } / (W * H)
            if cover > 0.4 { unit *= 0.94; continue }

            var best: (score: Double, at: [(x: Double, y: Double)])?
            for seed in 0..<64 {
                var at: [(x: Double, y: Double)] = (0..<count).map { i in
                    (rx[i] + steady(seed, i, 1) * max(W - 2 * rx[i], 0), ry[i] + steady(seed, i, 2) * max(H - 2 * ry[i], 0))
                }
                var overlap = 0.0
                for step in 0..<140 {
                    // Early on islands keep a wide berth, which spreads them out. By the end only real overlap counts.
                    let berth = 1.35 - 0.35 * min(Double(step) / 90, 1)
                    overlap = 0
                    for i in 0..<count {
                        for j in (i + 1)..<max(count, i + 1) {
                            let dx = at[j].x - at[i].x
                            let dy = (at[j].x == at[i].x && at[j].y == at[i].y) ? 0.5 : at[j].y - at[i].y
                            let sx = rx[i] + rx[j], sy = ry[i] + ry[j]
                            let touching = hypot(dx / sx, dy / sy)
                            if touching < 1 { overlap = max(overlap, 1 - touching) }
                            let d = touching / berth
                            guard d < 1 else { continue }
                            let move = (1 - d) / (2 * max(d, 0.05)) * 0.6
                            at[i].x -= dx * move; at[i].y -= dy * move
                            at[j].x += dx * move; at[j].y += dy * move
                        }
                    }
                    for i in 0..<count {
                        at[i].x = min(max(at[i].x, rx[i]), max(W - rx[i], rx[i]))
                        at[i].y = min(max(at[i].y, ry[i]), max(H - ry[i], ry[i]))
                    }
                }
                if fallback == nil || overlap < fallback!.overlap { fallback = (overlap, at, widths) }
                guard overlap <= 0.03 else { continue }
                let s = score(at, widths: widths, W: W, H: H)
                if best == nil || s > best!.score { best = (s, at) }
            }
            if let best {
                return (0..<count).map { Spot(centre: CGPoint(x: area.minX + best.at[$0].x, y: area.minY + best.at[$0].y), width: widths[$0]) }
            }
            unit *= 0.94
        }
        // Too many islands to keep apart even when small: the closest attempt is still better than nothing.
        guard let fallback else { return [] }
        return (0..<count).map { Spot(centre: CGPoint(x: area.minX + fallback.at[$0].x, y: area.minY + fallback.at[$0].y), width: fallback.widths[$0]) }
    }

    /// A steady value in 0…1 for this candidate, island and axis.
    private static func steady(_ seed: Int, _ index: Int, _ salt: Double) -> Double {
        let v = sin(Double(seed) * 7.13 + Double(index) * 12.9898 + salt * 78.233) * 43_758.5453
        return v - v.rounded(.down)
    }

    /// Higher is a better scatter. The last point is "New island" and only counts where it says so.
    private static func score(_ at: [(x: Double, y: Double)], widths: [Double], W: Double, H: Double) -> Double {
        let xs = at.map { $0.x / W }, ys = at.map { $0.y / H }
        let real = max(at.count - 1, 1)
        let ix = Array(xs.prefix(real)), iy = Array(ys.prefix(real))

        // No line or curve through the islands, whichever way round: not a row, a diagonal, a "<" or a ">".
        let curve = min(curveMiss(ix, along: iy), curveMiss(iy, along: ix))

        // Seen from the top or from the side the islands are spread along the edge, not bunched into stacks.
        func gaps(_ values: [Double]) -> (widest: Double, narrowest: Double) {
            let v = values.sorted()
            guard let first = v.first, let last = v.last else { return (1, 0) }
            let between = zip(v, v.dropFirst()).map { $1 - $0 }
            return (([first, 1 - last] + between).max() ?? 1, between.min() ?? 0)
        }
        let gx = gaps(ix), gy = gaps(iy)

        // Balanced: the weight of the islands sits near the middle of the map.
        let total = widths.reduce(0) { $0 + $1 * $1 }
        let cx = zip(xs, widths).reduce(0) { $0 + $1.0 * $1.1 * $1.1 } / total
        let cy = zip(ys, widths).reduce(0) { $0 + $1.0 * $1.1 * $1.1 } / total
        let balance = 1 - min(1, hypot(cx - 0.5, cy - 0.5) * 3)

        // Going down the screen the islands do not simply alternate left, right, left, right.
        let order = (0..<real).sorted { iy[$0] < iy[$1] }
        var turns = 0
        if real > 2 {
            for k in 0..<(real - 2) where (ix[order[k + 1]] - ix[order[k]]) * (ix[order[k + 2]] - ix[order[k + 1]]) < 0 { turns += 1 }
        }
        let zigzag = abs(Double(turns) / Double(max(real - 2, 1)) - 0.5) * 2

        // "New island" sits low on the screen, where a thumb reaches.
        let low = ys.last ?? 0

        return curve * 5 - gx.widest * 2.5 - gy.widest * 2.5 + min(gx.narrowest, 0.1) * 3 + min(gy.narrowest, 0.1) * 3
            + balance * 1.2 - zigzag * 0.6 + low * 0.8
    }

    /// How far, on average, the points sit from the best curve `v = a + b·t + c·t²` through them.
    /// Small means they line up along a line or a bend.
    private static func curveMiss(_ v: [Double], along t: [Double]) -> Double {
        guard v.count >= 4 else { return v.count < 3 ? 0 : 0.1 }
        var m = [[Double]](repeating: [Double](repeating: 0, count: 4), count: 3)
        for row in 0..<3 {
            for col in 0..<3 { m[row][col] = t.reduce(0) { $0 + pow($1, Double(row + col)) } }
            m[row][3] = zip(v, t).reduce(0) { $0 + $1.0 * pow($1.1, Double(row)) }
        }
        for col in 0..<3 {
            let pivot = (col..<3).max { abs(m[$0][col]) < abs(m[$1][col]) } ?? col
            guard abs(m[pivot][col]) > 1e-9 else { return 0 }
            m.swapAt(col, pivot)
            for row in 0..<3 where row != col {
                let f = m[row][col] / m[col][col]
                for k in 0..<4 { m[row][k] -= f * m[col][k] }
            }
        }
        let a = m[0][3] / m[0][0], b = m[1][3] / m[1][1], c = m[2][3] / m[2][2]
        let miss = zip(v, t).reduce(0) { $0 + pow($1.0 - (a + b * $1.1 + c * $1.1 * $1.1), 2) }
        return (miss / Double(v.count)).squareRoot()
    }
}
