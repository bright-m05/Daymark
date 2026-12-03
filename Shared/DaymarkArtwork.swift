import SwiftUI

/// Original compact mark: four advancing blocks, echoing the passage of days.
struct DaymarkEmblem: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let unit = min(rect.width / 5, rect.height / 5)
        for index in 0..<4 {
            path.addRect(CGRect(x: rect.minX + CGFloat(index) * unit,
                                y: rect.minY + CGFloat(3 - index) * unit,
                                width: unit * 1.7, height: unit * 1.7))
        }
        return path
    }
}

/// Drawn digits avoid font downloads and stay crisp at every screen scale.
struct PixelDayNumber: Shape {
    var text: String
    private static let digits: [Character: [String]] = [
        "0": ["01110","11011","11011","11011","11011","11011","01110"],
        "1": ["00110","01110","00110","00110","00110","00110","01111"],
        "2": ["01110","11011","00011","00110","01100","11000","11111"],
        "3": ["11110","00011","00011","01110","00011","00011","11110"],
        "4": ["11011","11011","11011","11111","00011","00011","00011"],
        "5": ["11111","11000","11000","11110","00011","00011","11110"],
        "6": ["01110","11000","11000","11110","11011","11011","01110"],
        "7": ["11111","00011","00110","00110","01100","01100","01100"],
        "8": ["01110","11011","11011","01110","11011","11011","01110"],
        "9": ["01110","11011","11011","01111","00011","00011","01110"],
        ".": ["00","00","00","00","00","11","11"]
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
