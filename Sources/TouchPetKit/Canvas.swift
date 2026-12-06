import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// An integer rectangle in canvas coordinates. The origin is the top-left.
public struct PixelRect: Hashable, Sendable {
    public var x: Int
    public var y: Int
    public var width: Int
    public var height: Int

    public init(x: Int, y: Int, width: Int, height: Int) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }

    public var isEmpty: Bool { width <= 0 || height <= 0 }
    public var maxX: Int { x + width }
    public var maxY: Int { y + height }
}

/// A mutable RGBA pixel buffer. One pixel is one point in the final image, so
/// the renderer works at a chunky, deliberately low resolution.
public struct Canvas: Equatable, Sendable {
    public let width: Int
    public let height: Int
    public private(set) var pixels: [UInt8]

    public init(width: Int, height: Int, color: RGB? = nil) {
        self.width = max(0, width)
        self.height = max(0, height)
        pixels = [UInt8](repeating: 0, count: self.width * self.height * 4)
        if let color {
            fill(PixelRect(x: 0, y: 0, width: self.width, height: self.height), color: color)
        }
    }

    // MARK: - Pixel access

    public func contains(x: Int, y: Int) -> Bool {
        x >= 0 && y >= 0 && x < width && y < height
    }

    public func color(atX x: Int, y: Int) -> RGB? {
        guard contains(x: x, y: y) else { return nil }
        let offset = (y * width + x) * 4
        return RGB(red: pixels[offset], green: pixels[offset + 1], blue: pixels[offset + 2])
    }

    public func alpha(atX x: Int, y: Int) -> UInt8 {
        guard contains(x: x, y: y) else { return 0 }
        return pixels[(y * width + x) * 4 + 3]
    }

    public mutating func setPixel(_ x: Int, _ y: Int, color: RGB, alpha: UInt8 = 255) {
        guard contains(x: x, y: y) else { return }
        let offset = (y * width + x) * 4
        pixels[offset] = color.red
        pixels[offset + 1] = color.green
        pixels[offset + 2] = color.blue
        pixels[offset + 3] = alpha
    }

    /// Removes a pixel, leaving a transparent hole. Used to break up blossom
    /// clusters so the canopy keeps glimpses of sky instead of reading as a
    /// solid cloud.
    public mutating func erasePixel(_ x: Int, _ y: Int) {
        guard contains(x: x, y: y) else { return }
        let offset = (y * width + x) * 4
        pixels[offset] = 0
        pixels[offset + 1] = 0
        pixels[offset + 2] = 0
        pixels[offset + 3] = 0
    }

    /// Mixes `color` into the existing pixel. `amount` is clamped to `0...1`.
    public mutating func blendPixel(_ x: Int, _ y: Int, color: RGB, amount: Double) {
        guard contains(x: x, y: y), let base = self.color(atX: x, y: y) else { return }
        setPixel(x, y, color: base.mixed(with: color, amount: amount))
    }

    /// Mixes `color` into every pixel of `rect`. Used by translucent overlays
    /// such as the scene caption plate.
    public mutating func blend(_ rect: PixelRect, color: RGB, amount: Double) {
        let clampedX = max(0, rect.x)
        let clampedY = max(0, rect.y)
        let clampedMaxX = min(width, rect.maxX)
        let clampedMaxY = min(height, rect.maxY)
        guard clampedX < clampedMaxX, clampedY < clampedMaxY else { return }
        for y in clampedY..<clampedMaxY {
            for x in clampedX..<clampedMaxX {
                blendPixel(x, y, color: color, amount: amount)
            }
        }
    }

    // MARK: - Shapes

    public mutating func fill(_ rect: PixelRect, color: RGB) {
        let clampedX = max(0, rect.x)
        let clampedY = max(0, rect.y)
        let clampedMaxX = min(width, rect.maxX)
        let clampedMaxY = min(height, rect.maxY)
        guard clampedX < clampedMaxX, clampedY < clampedMaxY else { return }

        for y in clampedY..<clampedMaxY {
            for x in clampedX..<clampedMaxX {
                setPixel(x, y, color: color)
            }
        }
    }

    public mutating func fillRounded(_ rect: PixelRect, radius: Int, color: RGB) {
        guard !rect.isEmpty else { return }
        let r = min(max(radius, 0), min(rect.width, rect.height) / 2)
        guard r > 0 else { return fill(rect, color: color) }

        for row in 0..<rect.height {
            let centerY = Double(row) + 0.5
            let cornerDistance: Double
            if centerY < Double(r) {
                cornerDistance = Double(r) - centerY
            } else if centerY > Double(rect.height - r) {
                cornerDistance = centerY - Double(rect.height - r)
            } else {
                cornerDistance = 0
            }

            var inset = 0
            if cornerDistance > 0 {
                let remaining = max(0, Double(r * r) - cornerDistance * cornerDistance)
                inset = Int((Double(r) - remaining.squareRoot()).rounded(.up))
            }
            inset = min(inset, rect.width / 2)
            fill(
                PixelRect(
                    x: rect.x + inset,
                    y: rect.y + row,
                    width: rect.width - inset * 2,
                    height: 1
                ),
                color: color
            )
        }
    }

    public mutating func fillEllipse(in rect: PixelRect, color: RGB) {
        guard !rect.isEmpty else { return }
        let radiusX = Double(rect.width) / 2
        let radiusY = Double(rect.height) / 2
        let centerX = Double(rect.x) + radiusX
        let centerY = Double(rect.y) + radiusY

        for row in 0..<rect.height {
            for column in 0..<rect.width {
                let nx = (Double(rect.x + column) + 0.5 - centerX) / radiusX
                let ny = (Double(rect.y + row) + 0.5 - centerY) / radiusY
                if nx * nx + ny * ny <= 1 {
                    setPixel(rect.x + column, rect.y + row, color: color)
                }
            }
        }
    }

    public mutating func drawLine(
        fromX: Int,
        fromY: Int,
        toX: Int,
        toY: Int,
        thickness: Int = 1,
        color: RGB
    ) {
        let deltaX = Double(toX - fromX)
        let deltaY = Double(toY - fromY)
        let steps = max(1, Int(max(abs(deltaX), abs(deltaY)).rounded(.up)))
        let size = max(1, thickness)

        for step in 0...steps {
            let t = Double(step) / Double(steps)
            let x = fromX + Int((deltaX * t).rounded())
            let y = fromY + Int((deltaY * t).rounded())
            fill(PixelRect(x: x, y: y, width: size, height: size), color: color)
        }
    }

    /// Adds a one-pixel border around every opaque pixel. Used to give the cat
    /// a clean silhouette without hand-authoring outlines.
    public mutating func outline(color: RGB) {
        guard width > 0, height > 0 else { return }

        var solid = [Bool](repeating: false, count: width * height)
        for y in 0..<height {
            for x in 0..<width {
                solid[y * width + x] = pixels[(y * width + x) * 4 + 3] > 0
            }
        }

        for y in 0..<height {
            for x in 0..<width where !solid[y * width + x] {
                let hasSolidNeighbor =
                    (x > 0 && solid[y * width + x - 1]) ||
                    (x + 1 < width && solid[y * width + x + 1]) ||
                    (y > 0 && solid[(y - 1) * width + x]) ||
                    (y + 1 < height && solid[(y + 1) * width + x])
                if hasSolidNeighbor {
                    setPixel(x, y, color: color)
                }
            }
        }
    }

    // MARK: - Composition

    /// Ordered-dither crossfade used when the scene or companion changes.
    /// At `progress` 0 the result is `from`; at 1 it is `to`. A 4×4 Bayer
    /// matrix keeps the transition crisp and deliberately pixelated instead of
    /// introducing alpha-blurred mush between two sharply drawn scenes.
    public static func ditherTransition(
        from: Canvas,
        to: Canvas,
        progress: Double
    ) -> Canvas {
        guard from.width == to.width, from.height == to.height else {
            return progress < 0.5 ? from : to
        }
        let matrix = ditherMatrix
        let t = min(max(progress, 0), 1)
        var result = Canvas(width: from.width, height: from.height)
        for y in 0..<from.height {
            for x in 0..<from.width {
                let threshold = (Double(matrix[(y & 3) * 4 + (x & 3)]) + 0.5) / 16
                let source = t > threshold ? to : from
                let offset = (y * from.width + x) * 4
                result.pixels[offset] = source.pixels[offset]
                result.pixels[offset + 1] = source.pixels[offset + 1]
                result.pixels[offset + 2] = source.pixels[offset + 2]
                result.pixels[offset + 3] = source.pixels[offset + 3]
            }
        }
        return result
    }

    /// 4×4 Bayer thresholds, 0...15.
    private static let ditherMatrix = [
        0, 8, 2, 10,
        12, 4, 14, 6,
        3, 11, 1, 9,
        15, 7, 13, 5,
    ]

    /// Copies opaque pixels from `sprite` onto the canvas. `flipped` mirrors
    /// the sprite horizontally inside the same bounding box.
    public mutating func blit(_ sprite: Canvas, x: Int, y: Int, flipped: Bool = false) {
        for row in 0..<sprite.height {
            for column in 0..<sprite.width {
                let alpha = sprite.alpha(atX: column, y: row)
                guard alpha > 0, let color = sprite.color(atX: column, y: row) else { continue }
                let destinationX = flipped ? x + (sprite.width - 1 - column) : x + column
                setPixel(destinationX, y + row, color: color)
            }
        }
    }

    public func flippedHorizontally() -> Canvas {
        var result = Canvas(width: width, height: height)
        for y in 0..<height {
            for x in 0..<width {
                result.setPixel(width - 1 - x, y, color: color(atX: x, y: y) ?? .black, alpha: alpha(atX: x, y: y))
            }
        }
        return result
    }

    /// Nearest-neighbour upscale, used for documentation snapshots.
    public func scaled(by factor: Int) -> Canvas {
        let factor = max(1, factor)
        var result = Canvas(width: width * factor, height: height * factor)
        for y in 0..<height {
            for x in 0..<width {
                guard let color = color(atX: x, y: y) else { continue }
                let alpha = alpha(atX: x, y: y)
                result.fill(
                    PixelRect(x: x * factor, y: y * factor, width: factor, height: factor),
                    color: color
                )
                if alpha < 255 {
                    for dy in 0..<factor {
                        for dx in 0..<factor {
                            result.setAlpha(atX: x * factor + dx, y: y * factor + dy, alpha: alpha)
                        }
                    }
                }
            }
        }
        return result
    }

    public mutating func clear() {
        for index in pixels.indices {
            pixels[index] = 0
        }
    }

    /// Swaps exact opaque colors in one pass. Used by the pet rig to recolor a
    /// single shared sprite into each companion's coat without a second
    /// rendering path. Transparent pixels are left alone.
    public mutating func replaceColors(_ mapping: [RGB: RGB]) {
        guard !mapping.isEmpty else { return }
        for index in stride(from: 0, to: pixels.count, by: 4) {
            guard pixels[index + 3] > 0 else { continue }
            let color = RGB(
                red: pixels[index],
                green: pixels[index + 1],
                blue: pixels[index + 2]
            )
            guard let replacement = mapping[color] else { continue }
            pixels[index] = replacement.red
            pixels[index + 1] = replacement.green
            pixels[index + 2] = replacement.blue
        }
    }

    private mutating func setAlpha(atX x: Int, y: Int, alpha: UInt8) {
        guard contains(x: x, y: y) else { return }
        pixels[(y * width + x) * 4 + 3] = alpha
    }

    // MARK: - Export

    public func makeCGImage() -> CGImage? {
        guard width > 0, height > 0 else { return nil }
        let data = Data(pixels) as CFData
        guard let provider = CGDataProvider(data: data) else { return nil }
        let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue)
        return CGImage(
            width: width,
            height: height,
            bitsPerComponent: 8,
            bitsPerPixel: 32,
            bytesPerRow: width * 4,
            space: colorSpace,
            bitmapInfo: bitmapInfo,
            provider: provider,
            decode: nil,
            shouldInterpolate: false,
            intent: .defaultIntent
        )
    }

    public func pngData(scale: Int = 1) -> Data? {
        guard let image = scaled(by: max(1, scale)).makeCGImage() else { return nil }
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(
            data, UTType.png.identifier as CFString, 1, nil
        ) else { return nil }
        CGImageDestinationAddImage(destination, image, nil)
        guard CGImageDestinationFinalize(destination) else { return nil }
        return data as Data
    }
}
