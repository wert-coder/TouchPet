import Foundation

/// The colors of the meadow at a given hour. Keyframes are interpolated with
/// a smoothstep so transitions through dawn and dusk feel gradual.
public struct Palette: Equatable, Sendable {
    public var skyTop: RGB
    public var skyMid: RGB
    public var skyHorizon: RGB
    public var hillFar: RGB
    public var hillNear: RGB
    public var ground: RGB
    public var groundEdge: RGB
    public var grass: RGB
    public var cloud: RGB
    /// 0 in full daylight, 1 at deep night. Drives stars, fireflies, the moon.
    public var nightness: Double

    public static func at(hour: Double) -> Palette {
        let wrapped = hour.truncatingRemainder(dividingBy: 24)
        let normalized = wrapped < 0 ? wrapped + 24 : wrapped

        for index in 0..<(keyframes.count - 1) {
            let a = keyframes[index]
            let b = keyframes[index + 1]
            guard normalized >= a.hour, normalized <= b.hour else { continue }
            let span = b.hour - a.hour
            let raw = span > 0 ? (normalized - a.hour) / span : 0
            let t = raw * raw * (3 - 2 * raw)
            return lerp(a.palette, b.palette, t)
        }

        return keyframes[0].palette
    }

    private static func lerp(_ a: Palette, _ b: Palette, _ t: Double) -> Palette {
        Palette(
            skyTop: .lerp(a.skyTop, b.skyTop, t),
            skyMid: .lerp(a.skyMid, b.skyMid, t),
            skyHorizon: .lerp(a.skyHorizon, b.skyHorizon, t),
            hillFar: .lerp(a.hillFar, b.hillFar, t),
            hillNear: .lerp(a.hillNear, b.hillNear, t),
            ground: .lerp(a.ground, b.ground, t),
            groundEdge: .lerp(a.groundEdge, b.groundEdge, t),
            grass: .lerp(a.grass, b.grass, t),
            cloud: .lerp(a.cloud, b.cloud, t),
            nightness: a.nightness + (b.nightness - a.nightness) * t
        )
    }

    private static let keyframes: [(hour: Double, palette: Palette)] = [
        (0, .night),
        (5, .lateNight),
        (6.5, .dawn),
        (8.5, .morning),
        (12.5, .noon),
        (16.5, .goldenHour),
        (18.7, .sunset),
        (20.3, .dusk),
        (22.5, .lateNight),
        (24, .night),
    ]

    private static let night = Palette(
        skyTop: RGB(hex: 0x04060D),
        skyMid: RGB(hex: 0x0A1022),
        skyHorizon: RGB(hex: 0x121B31),
        hillFar: RGB(hex: 0x0C1725),
        hillNear: RGB(hex: 0x071019),
        ground: RGB(hex: 0x081512),
        groundEdge: RGB(hex: 0x0E241D),
        grass: RGB(hex: 0x1B4234),
        cloud: RGB(hex: 0x1A2438),
        nightness: 1
    )

    private static let lateNight = Palette(
        skyTop: RGB(hex: 0x060A14),
        skyMid: RGB(hex: 0x0E1730),
        skyHorizon: RGB(hex: 0x1B2B48),
        hillFar: RGB(hex: 0x111F31),
        hillNear: RGB(hex: 0x0A1521),
        ground: RGB(hex: 0x0C1B17),
        groundEdge: RGB(hex: 0x143027),
        grass: RGB(hex: 0x23523F),
        cloud: RGB(hex: 0x2A3852),
        nightness: 0.85
    )

    private static let dawn = Palette(
        skyTop: RGB(hex: 0x2B2144),
        skyMid: RGB(hex: 0x7A4A63),
        skyHorizon: RGB(hex: 0xEE9B73),
        hillFar: RGB(hex: 0x3C3248),
        hillNear: RGB(hex: 0x241F30),
        ground: RGB(hex: 0x1A2C22),
        groundEdge: RGB(hex: 0x2A4B36),
        grass: RGB(hex: 0x3D6B4B),
        cloud: RGB(hex: 0xF3B79A),
        nightness: 0.30
    )

    private static let morning = Palette(
        skyTop: RGB(hex: 0x5CA5D6),
        skyMid: RGB(hex: 0x9ACBE6),
        skyHorizon: RGB(hex: 0xE9F2EE),
        hillFar: RGB(hex: 0x5E9C84),
        hillNear: RGB(hex: 0x3F7663),
        ground: RGB(hex: 0x2E6C46),
        groundEdge: RGB(hex: 0x3F8A57),
        grass: RGB(hex: 0x5AA86A),
        cloud: RGB(hex: 0xF7FBFD),
        nightness: 0
    )

    private static let noon = Palette(
        skyTop: RGB(hex: 0x3E8FD2),
        skyMid: RGB(hex: 0x7EC1E9),
        skyHorizon: RGB(hex: 0xD8EEF6),
        hillFar: RGB(hex: 0x639F86),
        hillNear: RGB(hex: 0x437A65),
        ground: RGB(hex: 0x327149),
        groundEdge: RGB(hex: 0x458F5C),
        grass: RGB(hex: 0x62B071),
        cloud: RGB(hex: 0xFFFFFF),
        nightness: 0
    )

    private static let goldenHour = Palette(
        skyTop: RGB(hex: 0x5B94C7),
        skyMid: RGB(hex: 0xABC9DA),
        skyHorizon: RGB(hex: 0xF4D6A4),
        hillFar: RGB(hex: 0x6B9277),
        hillNear: RGB(hex: 0x4A715C),
        ground: RGB(hex: 0x3A6C4A),
        groundEdge: RGB(hex: 0x4E8A5E),
        grass: RGB(hex: 0x6BAE72),
        cloud: RGB(hex: 0xFBE9C9),
        nightness: 0.02
    )

    private static let sunset = Palette(
        skyTop: RGB(hex: 0x3B4C87),
        skyMid: RGB(hex: 0x9C6A90),
        skyHorizon: RGB(hex: 0xF69B6B),
        hillFar: RGB(hex: 0x4B4A69),
        hillNear: RGB(hex: 0x32324A),
        ground: RGB(hex: 0x25402F),
        groundEdge: RGB(hex: 0x36563C),
        grass: RGB(hex: 0x477A50),
        cloud: RGB(hex: 0xF2A47C),
        nightness: 0.18
    )

    private static let dusk = Palette(
        skyTop: RGB(hex: 0x131A38),
        skyMid: RGB(hex: 0x2B2A55),
        skyHorizon: RGB(hex: 0x60456A),
        hillFar: RGB(hex: 0x1D2639),
        hillNear: RGB(hex: 0x131B2A),
        ground: RGB(hex: 0x12251F),
        groundEdge: RGB(hex: 0x1C3A2E),
        grass: RGB(hex: 0x2C5A43),
        cloud: RGB(hex: 0x4A3F5E),
        nightness: 0.72
    )
}
