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
    var glyphSpacing: CGFloat = 1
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
    static func width(of text: String, height: CGFloat, glyphSpacing: CGFloat = 1) -> CGFloat {
        columns(in: text.compactMap { digits[$0] }, spacing: glyphSpacing) * height / 7
    }

    private static func columns(in glyphs: [[String]], spacing: CGFloat) -> CGFloat {
        let strokes = glyphs.reduce(0) { $0 + $1[0].count }
        return CGFloat(strokes) + CGFloat(max(0, glyphs.count - 1)) * spacing
    }

    func path(in rect: CGRect) -> Path {
        let glyphs = text.compactMap { Self.digits[$0] }
        guard !glyphs.isEmpty else { return Path() }
        let columns = Self.columns(in: glyphs, spacing: glyphSpacing)
        let unit = min(rect.height / 7, rect.width / columns)
        var path = Path(); var offset: CGFloat = 0
        for glyph in glyphs {
            for (row, pixels) in glyph.enumerated() {
                for (column, pixel) in pixels.enumerated() where pixel == "1" {
                    path.addRect(CGRect(x: rect.minX + offset + CGFloat(column) * unit,
                                        y: rect.maxY - unit * 7 + CGFloat(row) * unit,
                                        width: unit, height: unit))
                }
            }
            offset += (CGFloat(glyph[0].count) + glyphSpacing) * unit
        }
        return path
    }
}

/// The Today state uses the same square-pixel construction as the day digits.
/// Chinese glyphs use a 15-row grid so their strokes remain distinct at small sizes.
struct PixelTodayLabel: View {
    let text: String
    var height: CGFloat = 28
    var body: some View {
        PixelTodayShape(english: text == "Today")
            .fill(.foreground)
            .overlay {
                PixelTodayShape(english: text == "Today")
                    .stroke(.foreground, style: StrokeStyle(lineWidth: height / 30, lineJoin: .miter))
            }
            .frame(width: height * (text == "Today" ? 29.0 / 7.0 : 66.0 / 15.0), height: height)
            .accessibilityLabel(text)
    }
}

private struct PixelTodayShape: Shape {
    let english: Bool
    private static let chinese = [
        ["000100000010000", "000000000010010", "111111110010001", "000000000010000", "011111101111111", "010000100010000", "010000100010100", "011111100010100", "000100000010100", "000100000110100", "010101000100100", "010100100100100", "100100101000100", "000100010000101", "001100100000011"],
        ["000111111111000", "000100000001000", "000111111111000", "000100000001000", "000100000001000", "000111111111000", "000000000000000", "111111111111111", "000000010000000", "000010010000000", "000010011111100", "000010010000000", "000101010000000", "001000110000000", "110000011111111"],
        ["000000010000000", "000000101000000", "000001000100000", "000010000010000", "000100000001000", "001000010000100", "110000001000011", "000000000000000", "000000000000000", "000111111111000", "000000000010000", "000000000100000", "000000001000000", "000000010000000", "000000100000000"],
        ["000000000000000", "001111111111100", "000000010000000", "000000010000000", "000000010000000", "111111111111111", "000000010000000", "000000010000000", "000000101000000", "000000101000000", "000001000100000", "000010000010000", "000100000001000", "001000000000100", "110000000000011"]
    ]
    private static let latin = [
        ["11111", "00100", "00100", "00100", "00100", "00100", "00100"],
        ["01110", "10001", "10001", "10001", "10001", "10001", "01110"],
        ["11110", "10001", "10001", "10001", "10001", "10001", "11110"],
        ["01110", "10001", "10001", "11111", "10001", "10001", "10001"],
        ["10001", "10001", "01010", "00100", "00100", "00100", "00100"]
    ]
    func path(in rect: CGRect) -> Path {
        let glyphs = english ? Self.latin : Self.chinese
        let rows = english ? 7 : 15
        let gap = english ? 1 : 2
        let columns = glyphs.reduce(0) { $0 + $1[0].count + gap } - gap
        let unit = min(rect.height / CGFloat(rows), rect.width / CGFloat(columns))
        var path = Path()
        var offset = 0
        for glyph in glyphs {
            for (row, pixels) in glyph.enumerated() {
                for (column, pixel) in pixels.enumerated() where pixel == "1" {
                    path.addRect(CGRect(x: rect.minX + CGFloat(offset + column) * unit,
                                        y: rect.maxY - CGFloat(rows - row) * unit,
                                        width: unit, height: unit))
                }
            }
            offset += glyph[0].count + gap
        }
        return path
    }
}
