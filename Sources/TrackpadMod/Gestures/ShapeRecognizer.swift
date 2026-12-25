import Foundation
import CoreGraphics

struct ShapeMatchResult {
    let shape: GestureShape
    let score: CGFloat
}

/// Pure Swift implementation of the $1 Unistroke Recognizer with strict matching guards.
final class ShapeRecognizer {
    static let shared = ShapeRecognizer()

    private let numPoints = 64
    private let squareSize: CGFloat = 250.0
    private let origin = CGPoint.zero
    private let angleRange: CGFloat = 35.0 * .pi / 180.0
    private let anglePrecision: CGFloat = 2.0 * .pi / 180.0
    private let phi: CGFloat = 0.5 * (-1.0 + sqrt(5.0))

    private struct Template {
        let shape: GestureShape
        let points: [CGPoint]
    }

    private var templates: [Template] = []

    private init() {
        templates = buildTemplates()
    }

    func recognize(_ rawPoints: [CGPoint], minScore: CGFloat = 0.78) -> ShapeMatchResult? {
        guard rawPoints.count >= 12 else { return nil }
        guard pathLength(rawPoints) >= 0.22 else { return nil }
        // Reject nearly-straight diagonal/horizontal/vertical drags so they never misfire as Check or V
        guard maxDeviationFromChord(rawPoints) >= 0.055 else { return nil }

        let candidate = normalize(rawPoints)
        var bestByShape: [GestureShape: CGFloat] = [:]

        for template in templates {
            let d = distanceAtBestAngle(candidate, template.points, a: -angleRange, b: angleRange, threshold: anglePrecision)
            if let existing = bestByShape[template.shape] {
                if d < existing { bestByShape[template.shape] = d }
            } else {
                bestByShape[template.shape] = d
            }
        }

        let halfDiagonal = 0.5 * sqrt(squareSize * squareSize + squareSize * squareSize)
        let ranked = bestByShape
            .map { (shape: $0.key, score: 1.0 - ($0.value / halfDiagonal)) }
            .sorted { $0.score > $1.score }

        guard let best = ranked.first else { return nil }
        guard best.score >= minScore else { return nil }

        // Require clear separation over the runner-up shape to avoid ambiguous matches
        if ranked.count > 1 {
            let runnerUp = ranked[1]
            guard (best.score - runnerUp.score) >= 0.04 else { return nil }
        }

        return ShapeMatchResult(shape: best.shape, score: best.score)
    }

    private func maxDeviationFromChord(_ pts: [CGPoint]) -> CGFloat {
        guard let first = pts.first, let last = pts.last else { return 0 }
        let chord = distance(first, last)
        guard chord > 0.001 else {
            // Closed loop (like a circle/triangle): check bounding box diagonal
            var minX = CGFloat.greatestFiniteMagnitude
            var maxX = -CGFloat.greatestFiniteMagnitude
            var minY = CGFloat.greatestFiniteMagnitude
            var maxY = -CGFloat.greatestFiniteMagnitude
            for p in pts {
                minX = min(minX, p.x); maxX = max(maxX, p.x)
                minY = min(minY, p.y); maxY = max(maxY, p.y)
            }
            return hypot(maxX - minX, maxY - minY) * 0.5
        }

        var maxDist: CGFloat = 0
        for p in pts {
            // Perpendicular distance from point p to line (first -> last)
            let num = abs((last.y - first.y) * p.x - (last.x - first.x) * p.y + last.x * first.y - last.y * first.x)
            maxDist = max(maxDist, num / chord)
        }
        return maxDist
    }

    private func buildTemplates() -> [Template] {
        var list: [Template] = []

        // Circle (counter-clockwise & clockwise)
        let circleCCW = (0...36).map { i -> CGPoint in
            let theta = CGFloat(i) * (2.0 * .pi / 36.0)
            return CGPoint(x: cos(theta), y: sin(theta))
        }
        let circleCW = Array(circleCCW.reversed())
        list.append(Template(shape: .circle, points: normalize(circleCCW)))
        list.append(Template(shape: .circle, points: normalize(circleCW)))

        // Checkmark (starts top-left, goes down-right, then up-right)
        let check: [CGPoint] = [
            CGPoint(x: 0.0, y: 0.45),
            CGPoint(x: 0.32, y: 0.0),
            CGPoint(x: 1.0, y: 0.95)
        ]
        list.append(Template(shape: .check, points: normalize(check)))

        // X (drawn as a continuous stroke)
        let xShape: [CGPoint] = [
            CGPoint(x: 0.0, y: 1.0),
            CGPoint(x: 1.0, y: 0.0),
            CGPoint(x: 1.0, y: 1.0),
            CGPoint(x: 0.0, y: 0.0)
        ]
        let xShapeAlt: [CGPoint] = [
            CGPoint(x: 0.0, y: 0.0),
            CGPoint(x: 1.0, y: 1.0),
            CGPoint(x: 1.0, y: 0.0),
            CGPoint(x: 0.0, y: 1.0)
        ]
        list.append(Template(shape: .x, points: normalize(xShape)))
        list.append(Template(shape: .x, points: normalize(xShapeAlt)))

        // Triangle
        let triCCW: [CGPoint] = [
            CGPoint(x: 0.5, y: 1.0),
            CGPoint(x: 0.0, y: 0.0),
            CGPoint(x: 1.0, y: 0.0),
            CGPoint(x: 0.5, y: 1.0)
        ]
        let triCW = Array(triCCW.reversed())
        list.append(Template(shape: .triangle, points: normalize(triCCW)))
        list.append(Template(shape: .triangle, points: normalize(triCW)))

        // Z shape
        let zShape: [CGPoint] = [
            CGPoint(x: 0.0, y: 1.0),
            CGPoint(x: 1.0, y: 1.0),
            CGPoint(x: 0.0, y: 0.0),
            CGPoint(x: 1.0, y: 0.0)
        ]
        list.append(Template(shape: .z, points: normalize(zShape)))

        // V shape
        let vShape: [CGPoint] = [
            CGPoint(x: 0.0, y: 1.0),
            CGPoint(x: 0.5, y: 0.0),
            CGPoint(x: 1.0, y: 1.0)
        ]
        list.append(Template(shape: .v, points: normalize(vShape)))

        return list
    }

    private func normalize(_ raw: [CGPoint]) -> [CGPoint] {
        var pts = resample(raw, n: numPoints)
        let radians = indicativeAngle(pts)
        pts = rotateBy(pts, radians: -radians)
        pts = scaleTo(pts, size: squareSize)
        pts = translateTo(pts, target: origin)
        return pts
    }

    private func resample(_ raw: [CGPoint], n: Int) -> [CGPoint] {
        var pts = raw
        let interval = pathLength(pts) / CGFloat(n - 1)
        guard interval > 0 else { return Array(repeating: raw[0], count: n) }

        var D: CGFloat = 0
        var newPts: [CGPoint] = [pts[0]]
        var i = 1
        while i < pts.count {
            let d = distance(pts[i - 1], pts[i])
            if (D + d) >= interval {
                let t = (interval - D) / d
                let q = CGPoint(
                    x: pts[i - 1].x + t * (pts[i].x - pts[i - 1].x),
                    y: pts[i - 1].y + t * (pts[i].y - pts[i - 1].y)
                )
                newPts.append(q)
                pts.insert(q, at: i)
                D = 0
            } else {
                D += d
            }
            i += 1
        }
        if newPts.count < n, let last = pts.last {
            while newPts.count < n { newPts.append(last) }
        }
        return Array(newPts.prefix(n))
    }

    private func indicativeAngle(_ pts: [CGPoint]) -> CGFloat {
        let c = centroid(pts)
        return atan2(c.y - pts[0].y, c.x - pts[0].x)
    }

    private func rotateBy(_ pts: [CGPoint], radians: CGFloat) -> [CGPoint] {
        let c = centroid(pts)
        let cosA = cos(radians)
        let sinA = sin(radians)
        return pts.map { p in
            let qx = (p.x - c.x) * cosA - (p.y - c.y) * sinA + c.x
            let qy = (p.x - c.x) * sinA + (p.y - c.y) * cosA + c.y
            return CGPoint(x: qx, y: qy)
        }
    }

    private func scaleTo(_ pts: [CGPoint], size: CGFloat) -> [CGPoint] {
        var minX = CGFloat.greatestFiniteMagnitude
        var maxX = -CGFloat.greatestFiniteMagnitude
        var minY = CGFloat.greatestFiniteMagnitude
        var maxY = -CGFloat.greatestFiniteMagnitude
        for p in pts {
            minX = min(minX, p.x)
            maxX = max(maxX, p.x)
            minY = min(minY, p.y)
            maxY = max(maxY, p.y)
        }
        let width = max(maxX - minX, 0.001)
        let height = max(maxY - minY, 0.001)
        return pts.map { p in
            CGPoint(x: p.x * (size / width), y: p.y * (size / height))
        }
    }

    private func translateTo(_ pts: [CGPoint], target: CGPoint) -> [CGPoint] {
        let c = centroid(pts)
        return pts.map { p in
            CGPoint(x: p.x + target.x - c.x, y: p.y + target.y - c.y)
        }
    }

    private func distanceAtBestAngle(_ pts: [CGPoint], _ tmpl: [CGPoint], a: CGFloat, b: CGFloat, threshold: CGFloat) -> CGFloat {
        var a = a
        var b = b
        var x1 = phi * a + (1.0 - phi) * b
        var f1 = distanceAtAngle(pts, tmpl, x1)
        var x2 = (1.0 - phi) * a + phi * b
        var f2 = distanceAtAngle(pts, tmpl, x2)
        while abs(b - a) > threshold {
            if f1 < f2 {
                b = x2
                x2 = x1
                f2 = f1
                x1 = phi * a + (1.0 - phi) * b
                f1 = distanceAtAngle(pts, tmpl, x1)
            } else {
                a = x1
                x1 = x2
                f1 = f2
                x2 = (1.0 - phi) * a + phi * b
                f2 = distanceAtAngle(pts, tmpl, x2)
            }
        }
        return min(f1, f2)
    }

    private func distanceAtAngle(_ pts: [CGPoint], _ tmpl: [CGPoint], _ radians: CGFloat) -> CGFloat {
        let rotated = rotateBy(pts, radians: radians)
        return pathDistance(rotated, tmpl)
    }

    private func pathDistance(_ a: [CGPoint], _ b: [CGPoint]) -> CGFloat {
        let count = min(a.count, b.count)
        guard count > 0 else { return .greatestFiniteMagnitude }
        var sum: CGFloat = 0
        for i in 0..<count {
            sum += distance(a[i], b[i])
        }
        return sum / CGFloat(count)
    }

    private func centroid(_ pts: [CGPoint]) -> CGPoint {
        var sx: CGFloat = 0
        var sy: CGFloat = 0
        for p in pts {
            sx += p.x
            sy += p.y
        }
        let n = CGFloat(max(pts.count, 1))
        return CGPoint(x: sx / n, y: sy / n)
    }

    private func pathLength(_ pts: [CGPoint]) -> CGFloat {
        guard pts.count > 1 else { return 0 }
        var d: CGFloat = 0
        for i in 1..<pts.count {
            d += distance(pts[i - 1], pts[i])
        }
        return d
    }

    private func distance(_ a: CGPoint, _ b: CGPoint) -> CGFloat {
        hypot(b.x - a.x, b.y - a.y)
    }
}
