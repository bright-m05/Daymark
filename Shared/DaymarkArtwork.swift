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
        for step in -8...8 {
            let x = rect.minX + CGFloat(step) * rect.width * 0.25
            var diagonal = Path()
            diagonal.move(to: CGPoint(x: x, y: rect.minY))
            diagonal.addLine(to: CGPoint(x: x + rect.width, y: rect.maxY))
            let stroked = diagonal.strokedPath(StrokeStyle(lineWidth: stripe))
            path.addPath(stroked.intersection(Path(inset)))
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
