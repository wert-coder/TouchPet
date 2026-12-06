import Foundation

/// A packed sRGB color used by the CPU renderer.
public struct RGB: Hashable, Sendable {
    public var red: UInt8
    public var green: UInt8
    public var blue: UInt8

    public init(red: UInt8, green: UInt8, blue: UInt8) {
        self.red = red
        self.green = green
        self.blue = blue
    }

    /// Creates a color from a `0xRRGGBB` literal.
    public init(hex: UInt32) {
        red = UInt8((hex >> 16) & 0xFF)
        green = UInt8((hex >> 8) & 0xFF)
        blue = UInt8(hex & 0xFF)
    }

    public static let black = RGB(hex: 0x000000)
    public static let white = RGB(hex: 0xFFFFFF)

    /// Linear interpolation in sRGB space. `t` is clamped to `0...1`.
    public static func lerp(_ start: RGB, _ end: RGB, _ t: Double) -> RGB {
        let t = min(max(t, 0), 1)
        func channel(_ a: UInt8, _ b: UInt8) -> UInt8 {
            UInt8((Double(a) + (Double(b) - Double(a)) * t).rounded())
        }
        return RGB(
            red: channel(start.red, end.red),
            green: channel(start.green, end.green),
            blue: channel(start.blue, end.blue)
        )
    }

    public func mixed(with other: RGB, amount: Double) -> RGB {
        .lerp(self, other, amount)
    }

    /// Relative luminance in `0...1`, useful for contrast checks and tests.
    public var luminance: Double {
        (0.2126 * Double(red) + 0.7152 * Double(green) + 0.0722 * Double(blue)) / 255
    }
}
