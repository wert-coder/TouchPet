import Foundation

/// A transient canopy shake. `SceneOptions.time` stays the shared animation
/// clock; this value only carries how long ago the impulse happened and the
/// seed that makes the burst reproducible.
public struct CanopyShake: Equatable, Sendable {
    /// The burst is fully gone by this age. The branch wobble decays sooner.
    public static let maximumAge = 2.4

    public var age: Double
    public var seed: UInt64
    public var strength: Double

    public init(age: Double = 0, seed: UInt64 = 0, strength: Double = 1) {
        self.age = age
        self.seed = seed
        self.strength = strength
    }

    public var isActive: Bool {
        age >= 0 && age < Self.maximumAge && strength > 0
    }
}

/// Shared rendering for a shakeable canopy. The geometry and palette stay in
/// the scene; this type owns the damped branch offset and the capped burst so
/// Cherry, Autumn, and future scenes feel like the same physical gesture.
enum CanopyBurst {
    enum Style {
        case blossom
        case leaf
        case snow

        var particleCount: Int {
            switch self {
            case .blossom, .leaf: 22
            case .snow: 24
            }
        }

        var gravity: Double {
            switch self {
            case .blossom: 18
            case .leaf: 22
            case .snow: 5
            }
        }

        var fallSpeed: ClosedRange<Double> {
            switch self {
            case .blossom: 9...19
            case .leaf: 10...22
            case .snow: 4...10
            }
        }

        var drift: Double {
            switch self {
            case .blossom: 2.8
            case .leaf: 3.4
            case .snow: 1.6
            }
        }
    }

    /// One or two pixels of damped branch motion. The trunk is drawn outside
    /// this offset, so only the canopy reads as disturbed.
    static func swayOffset(_ shake: CanopyShake?) -> Int {
        guard let shake, shake.isActive else { return 0 }
        let age = shake.age
        guard age < 0.75 else { return 0 }

        let decay = max(0, 1 - age / 0.75)
        let wave = sin(age * 34 + 0.4)
        let offset = wave * decay * 2.4 * min(1, shake.strength)
        return max(-2, min(2, Int(offset.rounded())))
    }

    static func draw(
        _ canvas: inout Canvas,
        style: Style,
        palette: Palette,
        shake: CanopyShake?,
        originX: Int,
        canopyWidth: Int,
        canopyTop: Int,
        canopyBottom: Int
    ) {
        guard let shake, shake.isActive, canopyWidth > 0 else { return }
        guard shake.age >= 0, shake.age < CanopyShake.maximumAge else { return }

        let tones = tones(for: style, palette: palette)
        let age = shake.age

        for index in 0..<style.particleCount {
            var rng = SplitMix64(
                seed: shake.seed &+ UInt64(index) &* 0x9E37_79B9_7F4A_7C15
            )
            let spawnX = originX + rng.int(in: 0...(canopyWidth - 1))
            let spawnY = rng.double(
                in: Double(canopyTop)...Double(max(canopyTop, canopyBottom))
            )
            let velocityX = rng.double(in: -16...16)
            let velocityY = rng.double(in: style.fallSpeed)
            let lifetime = rng.double(in: 1.15...2.05)
            let phase = rng.double(in: 0...6.283)
            let flutter = rng.double(in: 0.8...2.6)
            let tone = rng.int(in: 0...(tones.count - 1))
            let wide = rng.unitDouble() > 0.45

            guard age < lifetime else { continue }

            let drift = sin(age * 3.8 + phase) * flutter
            let x = Int(
                (Double(spawnX) + velocityX * age + drift * style.drift).rounded()
            )
            let y = Int(
                (spawnY + velocityY * age + 0.5 * style.gravity * age * age).rounded()
            )
            let fade = min(1, age * 14, (lifetime - age) * 5)
            guard fade > 0.01 else { continue }

            canvas.blendPixel(x, y, color: tones[tone], amount: max(0.12, fade))
            if wide {
                canvas.blendPixel(
                    x + 1,
                    y,
                    color: tones[(tone + 1) % tones.count],
                    amount: max(0.08, fade * 0.62)
                )
            }
        }
    }

    private static func tones(for style: Style, palette: Palette) -> [RGB] {
        let night = palette.nightness * 0.5

        switch style {
        case .blossom:
            return [
                RGB(hex: 0xFFD9E4).mixed(with: palette.skyMid, amount: night),
                RGB(hex: 0xF3A4BD).mixed(with: palette.skyMid, amount: night),
                RGB(hex: 0xD97C9B).mixed(with: palette.skyMid, amount: night),
            ]
        case .leaf:
            return [
                RGB(hex: 0xF0B24E).mixed(with: palette.skyMid, amount: night),
                RGB(hex: 0xD9742D).mixed(with: palette.skyMid, amount: night),
                RGB(hex: 0xB94A2E).mixed(with: palette.skyMid, amount: night),
                RGB(hex: 0x8F3A25).mixed(with: palette.skyMid, amount: night),
            ]
        case .snow:
            return [
                RGB(hex: 0xF4FAFC).mixed(with: palette.skyMid, amount: night * 0.6),
                RGB(hex: 0xE8F1F5).mixed(with: palette.skyMid, amount: night * 0.6),
                RGB(hex: 0xB9CEDC).mixed(with: palette.skyMid, amount: night * 0.6),
            ]
        }
    }
}
