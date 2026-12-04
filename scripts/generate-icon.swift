import AppKit
import ImageIO
import UniformTypeIdentifiers

// Usage: swift scripts/generate-icon.swift /path/to/AppIcon.png
// Core Graphics allocates exact pixels, independently of the Mac's Retina scale.
// No NSImage.lockFocus(), system fonts, external image, or pre-rounded icon mask.
let pixels = 1024
let side = CGFloat(pixels)
guard CommandLine.arguments.count == 2 else {
    fatalError("Usage: generate-icon.swift /path/to/AppIcon.png")
}
let output = URL(fileURLWithPath: CommandLine.arguments[1])
try FileManager.default.createDirectory(at: output.deletingLastPathComponent(), withIntermediateDirectories: true)
let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!

func color(_ hex: UInt32) -> CGColor {
    CGColor(colorSpace: colorSpace, components: [
        CGFloat((hex >> 16) & 255) / 255,
        CGFloat((hex >> 8) & 255) / 255,
        CGFloat(hex & 255) / 255, 1
    ])!
}

func drawIcon(background: UInt32, ink: UInt32, at url: URL) throws {
    guard let context = CGContext(data: nil, width: pixels, height: pixels,
                                  bitsPerComponent: 8, bytesPerRow: pixels * 4,
                                  space: colorSpace,
                                  bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else {
        fatalError("Could not allocate a 1024 × 1024 sRGB bitmap")
    }
    context.setFillColor(color(background))
    context.fill(CGRect(x: 0, y: 0, width: side, height: side))
    // Use top-left coordinates to match the documented source SVG.
    context.translateBy(x: 0, y: side)
    context.scaleBy(x: 1, y: -1)
    let frame = CGRect(x: 232, y: 232, width: 560, height: 560)
    context.setStrokeColor(color(ink))
    context.setLineCap(.butt)
    context.setLineJoin(.miter)
    context.saveGState()
    context.clip(to: frame)
    context.setLineWidth(24)
    // Parallel top-left to bottom-right lines, clipped by the square outline.
    for offset in stride(from: -448, through: 448, by: 112) {
        context.move(to: CGPoint(x: frame.minX + CGFloat(offset), y: frame.minY))
        context.addLine(to: CGPoint(x: frame.maxX + CGFloat(offset), y: frame.maxY))
    }
    context.strokePath()
    context.restoreGState()
    context.setLineWidth(28)
    context.stroke(frame)

    guard let image = context.makeImage(), image.width == pixels, image.height == pixels,
          let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
        fatalError("Could not create exact-size PNG output")
    }
    CGImageDestinationAddImage(destination, image, nil)
    guard CGImageDestinationFinalize(destination) else { fatalError("PNG export failed: \(url.path)") }
    print("\(url.lastPathComponent): \(image.width) × \(image.height), sRGB, opaque")
}

func variant(_ suffix: String) -> URL {
    output.deletingLastPathComponent()
        .appendingPathComponent(output.deletingPathExtension().lastPathComponent + "-" + suffix + ".png")
}

try drawIcon(background: 0xF4F4F1, ink: 0x6265AE, at: output)
try drawIcon(background: 0x202126, ink: 0xBFC1FA, at: variant("dark"))
// Neutral grayscale source for iOS's user-selected tint treatment.
try drawIcon(background: 0x171717, ink: 0xE9E9E9, at: variant("tinted"))
