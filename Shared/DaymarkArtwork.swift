import SwiftUI

/// Shared hatched day-square mark, matching the approved paper study.
struct DaymarkEmblem: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let inset = rect.insetBy(dx: rect.width * 0.10, dy: rect.height * 0.10)
        let edge = rect.width * 0.06
        path.addRect(CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: edge))
        path.addRect(CGRect(x: rect.minX, y: rect.maxY-edge, width: rect.width, height: edge))
        path.addRect(CGRect(x: rect.minX, y: rect.minY, width: edge, height: rect.height))
        path.addRect(CGRect(x: rect.maxX-edge, y: rect.minY, width: edge, height: rect.height))
        let stripe = rect.width * 0.07
        let side = inset.width
        // Clip each stripe polygon explicitly; boolean Shape paths can merge
        // the stroked contours into a solid square at small render sizes.
        for step in -5...5 {
            let x = CGFloat(step) * rect.width * 0.25
            var points = [CGPoint(x: x, y: 0), CGPoint(x: x + stripe, y: 0),
                          CGPoint(x: x + stripe + side, y: side), CGPoint(x: x + side, y: side)]
            for boundary in [CGFloat(0), side] {
                var clipped: [CGPoint] = []
                for index in points.indices {
                    let p = points[index], q = points[(index + 1) % points.count]
                    let pIn = boundary == 0 ? p.x >= 0 : p.x <= side
                    let qIn = boundary == 0 ? q.x >= 0 : q.x <= side
                    if pIn { clipped.append(p) }
                    if pIn != qIn {
                        let t = (boundary - p.x) / (q.x - p.x)
                        clipped.append(CGPoint(x: boundary, y: p.y + t * (q.y - p.y)))
                    }
                }
                points = clipped
            }
            if let first = points.first {
                path.move(to: CGPoint(x: inset.minX + first.x, y: inset.minY + first.y))
                for point in points.dropFirst() { path.addLine(to: CGPoint(x: inset.minX + point.x, y: inset.minY + point.y)) }
                path.closeSubpath()
            }
        }
        return path
    }
}

/// Drawn digits avoid font downloads and stay crisp at every screen scale.
struct PixelDayNumber: Shape {
    var text: String
    private static let digits: [Character: [String]] = [
        "0": ["01110", "10001", "10011", "10101", "11001", "10001", "01110"],
        "1": ["00100", "01100", "00100", "00100", "00100", "00100", "11111"],
        "2": ["01110", "10001", "00001", "00110", "01000", "10000", "11111"],
        "3": ["11110", "00001", "00001", "01110", "00001", "00001", "11110"],
        "4": ["00010", "00110", "01010", "10010", "11111", "00010", "00010"],
        "5": ["11111", "10000", "10000", "11110", "00001", "00001", "11110"],
        "6": ["01110", "10000", "10000", "11110", "10001", "10001", "01110"],
        "7": ["11111", "00001", "00010", "00100", "01000", "01000", "01000"],
        "8": ["01110", "10001", "10001", "01110", "10001", "10001", "01110"],
        "9": ["01110", "10001", "10001", "01111", "00001", "00001", "01110"],
        ".": ["0", "0", "0", "0", "0", "0", "1"]
    ]
    func path(in rect: CGRect) -> Path {
        let glyphs = text.compactMap { Self.digits[$0] }
        guard !glyphs.isEmpty else { return Path() }
        let columns = glyphs.reduce(0) { $0 + $1[0].count + 1 } - 1
        let unit = min(rect.height / 7, rect.width / CGFloat(columns))
        var path = Path(); var offset: CGFloat = 0
        for glyph in glyphs {
            for (row, pixels) in glyph.enumerated() {
                for (column, pixel) in pixels.enumerated() where pixel == "1" {
                    path.addRect(CGRect(x: rect.minX + offset + CGFloat(column) * unit,
                                        y: rect.maxY - unit * 7 + CGFloat(row) * unit,
                                        width: unit, height: unit))
                }
            }
            offset += CGFloat(glyph[0].count + 1) * unit
        }
        return path
    }
}
