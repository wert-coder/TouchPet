import Foundation

/// Everything that happens inside the bar at one instant.
public struct SceneState: Sendable {
    public var catX: Double
    public var catPose: CatPose
    public var particles: [Particle]

    public init(catX: Double, catPose: CatPose = CatPose(), particles: [Particle] = []) {
        self.catX = catX
        self.catPose = catPose
        self.particles = particles
    }
}

/// Presentation options for one rendered frame.
public struct SceneOptions: Sendable {
    public var width: Int
    /// Local hour in `0..<24`.
    public var hour: Double
    /// Animation clock in seconds. Deterministic snapshots pass a fixed value.
    public var time: Double
    public var showEscapeKey: Bool
    public var escapePressed: Bool

    public init(
        width: Int = 1000,
        hour: Double = 12,
        time: Double = 0,
        showEscapeKey: Bool = false,
        escapePressed: Bool = false
    ) {
        self.width = width
        self.hour = hour
        self.time = time
        self.showEscapeKey = showEscapeKey
        self.escapePressed = escapePressed
    }
}

/// Draws the meadow: sky, celestial body, clouds, hills, grass, fireflies,
/// the cat, particles, and the escape key.
public enum WorldRenderer {
    public static let barHeight = 30
    public static let groundTop = 24
    public static let catGroundY = 25
    public static let escapeRegionWidth = 52

    public static func render(state: SceneState, options: SceneOptions) -> Canvas {
        let width = max(1, options.width)
        var canvas = Canvas(width: width, height: barHeight)
        let palette = Palette.at(hour: options.hour)

        drawSky(&canvas, palette: palette)
        drawStars(&canvas, palette: palette, time: options.time, width: width)
        drawCelestialBody(&canvas, palette: palette, hour: options.hour, width: width)
        drawClouds(&canvas, palette: palette, time: options.time, width: width)
        drawHills(&canvas, palette: palette, width: width)
        drawGround(&canvas, palette: palette, width: width)
        drawFireflies(&canvas, palette: palette, time: options.time, width: width)

        drawShadow(&canvas, palette: palette, catX: state.catX)
        drawCat(&canvas, state: state)
        drawParticles(&canvas, particles: state.particles)

        if options.showEscapeKey {
            drawEscapeKey(&canvas, palette: palette, pressed: options.escapePressed)
        }

        return canvas
    }

    // MARK: - Sky

    private static func drawSky(_ canvas: inout Canvas, palette: Palette) {
        for y in 0..<barHeight {
            let t = Double(y) / Double(groundTop)
            let color: RGB
            if t < 0.55 {
                color = .lerp(palette.skyTop, palette.skyMid, t / 0.55)
            } else {
                color = .lerp(palette.skyMid, palette.skyHorizon, (t - 0.55) / 0.45)
            }
            canvas.fill(PixelRect(x: 0, y: y, width: canvas.width, height: 1), color: color)
        }
    }

    private static func drawStars(
        _ canvas: inout Canvas,
        palette: Palette,
        time: Double,
        width: Int
    ) {
        guard palette.nightness > 0.05 else { return }
        for star in Environment.stars {
            let twinkle = 0.55 + 0.45 * sin(time * 0.8 + star.phase)
            let intensity = palette.nightness * star.brightness * twinkle
            guard intensity > 0.08 else { continue }
            let x = Int(star.xFraction * Double(width))
            let y = star.y
            guard canvas.contains(x: x, y: y) else { continue }
            canvas.blendPixel(x, y, color: starColor, amount: min(1, intensity))
            if star.brightness > 0.82 {
                canvas.blendPixel(x - 1, y, color: starColor, amount: intensity * 0.35)
                canvas.blendPixel(x + 1, y, color: starColor, amount: intensity * 0.35)
                canvas.blendPixel(x, y + 1, color: starColor, amount: intensity * 0.25)
            }
        }
    }

    private static func drawCelestialBody(
        _ canvas: inout Canvas,
        palette: Palette,
        hour: Double,
        width: Int
    ) {
        let sunProgress = (hour - 6) / 13
        if sunProgress > 0, sunProgress < 1 {
            let elevation = sin(.pi * sunProgress)
            let x = Int(Double(width) * (0.16 + 0.68 * sunProgress))
            let y = Int(18 - elevation * 12)
            drawDisc(&canvas, x: x, y: y, radius: 4, color: RGB(hex: 0xFFE9A8))
            drawRing(&canvas, x: x, y: y, radius: 6, color: RGB(hex: 0xF6D98A), amount: 0.35)
        }

        let moonHour = hour < 12 ? hour + 24 : hour
        let moonProgress = (moonHour - 19) / 11
        if moonProgress > 0, moonProgress < 1 {
            let elevation = sin(.pi * moonProgress)
            let x = Int(Double(width) * (0.20 + 0.60 * moonProgress))
            let y = Int(17 - elevation * 10)
            let moon = RGB(hex: 0xF1E8C8)
            drawDisc(&canvas, x: x, y: y, radius: 3, color: moon)
            drawRing(&canvas, x: x, y: y, radius: 5, color: moon, amount: 0.16)
            canvas.blendPixel(x - 1, y, color: RGB(hex: 0xC9BFA0), amount: 0.7)
            canvas.blendPixel(x + 1, y + 1, color: RGB(hex: 0xC9BFA0), amount: 0.55)
        }
    }

    private static func drawDisc(_ canvas: inout Canvas, x: Int, y: Int, radius: Int, color: RGB) {
        canvas.fillEllipse(
            in: PixelRect(x: x - radius, y: y - radius, width: radius * 2 + 1, height: radius * 2 + 1),
            color: color
        )
    }

    private static func drawRing(
        _ canvas: inout Canvas,
        x: Int,
        y: Int,
        radius: Int,
        color: RGB,
        amount: Double
    ) {
        var angle = 0.0
        while angle < 2 * .pi {
            let px = x + Int((cos(angle) * Double(radius)).rounded())
            let py = y + Int((sin(angle) * Double(radius)).rounded())
            canvas.blendPixel(px, py, color: color, amount: amount)
            angle += 0.35
        }
    }

    private static func drawClouds(
        _ canvas: inout Canvas,
        palette: Palette,
        time: Double,
        width: Int
    ) {
        guard palette.nightness < 0.45 else { return }
        let span = Double(width) + 160
        for cloud in Environment.clouds {
            let drift = time * cloud.speed
            let x = Int((cloud.xFraction * span + drift).truncatingRemainder(dividingBy: span) - 80)
            let y = cloud.y
            let color = palette.cloud
            canvas.fillRounded(PixelRect(x: x, y: y + 2, width: 18, height: 4), radius: 2, color: color)
            canvas.fillRounded(PixelRect(x: x + 6, y: y, width: 13, height: 6), radius: 3, color: color)
            canvas.fillRounded(PixelRect(x: x + 14, y: y + 2, width: 10, height: 4), radius: 2, color: color)
        }
    }

    // MARK: - Terrain

    private static func farHillTop(x: Int) -> Int {
        let fx = Double(x)
        return Int((20.0 - 2.6 * sin(fx * 0.013 + 0.7) - 1.8 * sin(fx * 0.004 + 2.0)).rounded())
    }

    private static func nearHillTop(x: Int) -> Int {
        let fx = Double(x)
        return Int((22.4 - 1.8 * sin(fx * 0.021 + 1.7) - 1.2 * sin(fx * 0.007 + 0.3)).rounded())
    }

    private static func drawHills(_ canvas: inout Canvas, palette: Palette, width: Int) {
        for x in 0..<width {
            let farTop = farHillTop(x: x)
            if farTop < groundTop {
                canvas.fill(PixelRect(x: x, y: farTop, width: 1, height: groundTop - farTop), color: palette.hillFar)
            }
        }

        for enemy in Environment.pines {
            drawPine(&canvas, x: Int(enemy.xFraction * Double(width)), palette: palette)
        }

        for x in 0..<width {
            let nearTop = nearHillTop(x: x)
            if nearTop < groundTop {
                canvas.fill(
                    PixelRect(x: x, y: nearTop, width: 1, height: groundTop - nearTop),
                    color: palette.hillNear
                )
            }
        }
    }

    private static func drawPine(_ canvas: inout Canvas, x: Int, palette: Palette) {
        guard canvas.contains(x: x, y: groundTop - 1) else { return }
        let baseY = max(2, farHillTop(x: x) + 2)
        let height = 7
        let color = palette.hillNear.mixed(with: .black, amount: 0.35)
        for row in 0..<height {
            let halfWidth = Int((Double(row) / Double(height) * 3.2).rounded())
            canvas.fill(
                PixelRect(x: x - halfWidth, y: baseY - height + row, width: halfWidth * 2 + 1, height: 1),
                color: color
            )
        }
        canvas.fill(PixelRect(x: x, y: baseY, width: 1, height: 2), color: color)
    }

    private static func drawGround(_ canvas: inout Canvas, palette: Palette, width: Int) {
        canvas.fill(
            PixelRect(x: 0, y: groundTop, width: width, height: barHeight - groundTop),
            color: palette.ground
        )
        canvas.fill(PixelRect(x: 0, y: groundTop, width: width, height: 1), color: palette.groundEdge)

        for blade in Environment.blades {
            let x = Int(blade.xFraction * Double(width))
            let top = groundTop - blade.height
            let color = palette.grass.mixed(with: .white, amount: blade.tint * 0.18)
            canvas.fill(PixelRect(x: x, y: top, width: 1, height: blade.height), color: color)
        }

        guard palette.nightness < 0.4 else { return }
        for flower in Environment.flowers {
            let x = Int(flower.xFraction * Double(width))
            let petal = flower.warm
                ? RGB(hex: 0xFFD9E2).mixed(with: palette.skyHorizon, amount: 0.15)
                : RGB(hex: 0xFFF3C4)
            canvas.fill(PixelRect(x: x, y: groundTop - 2, width: 1, height: 2), color: palette.grass)
            canvas.setPixel(x, groundTop - 3, color: petal)
        }
    }

    // MARK: - Fireflies

    private static func drawFireflies(
        _ canvas: inout Canvas,
        palette: Palette,
        time: Double,
        width: Int
    ) {
        guard palette.nightness > 0.12 else { return }
        let glow = RGB(hex: 0xFFE9A8)
        for fly in Environment.fireflies {
            let x = Int(fly.xFraction * Double(width) + sin(time * 0.6 + fly.phase) * 7)
            let y = Int(Double(fly.y) + cos(time * 0.8 + fly.phase) * 2)
            let pulse = 0.55 + 0.45 * sin(time * 1.6 + fly.phase * 2)
            let strength = palette.nightness * pulse
            guard strength > 0.2 else { continue }
            canvas.blendPixel(x - 1, y, color: glow, amount: strength * 0.25)
            canvas.blendPixel(x + 1, y, color: glow, amount: strength * 0.25)
            canvas.blendPixel(x, y - 1, color: glow, amount: strength * 0.25)
            canvas.blendPixel(x, y + 1, color: glow, amount: strength * 0.25)
            canvas.setPixel(x, y, color: glow.mixed(with: .white, amount: 0.25))
        }
    }

    // MARK: - Cat and particles

    private static func drawShadow(_ canvas: inout Canvas, palette: Palette, catX: Double) {
        let color = palette.ground.mixed(with: .black, amount: 0.35)
        canvas.fillEllipse(
            in: PixelRect(x: Int(catX) - 9, y: groundTop, width: 18, height: 3),
            color: color
        )
    }

    private static func drawCat(_ canvas: inout Canvas, state: SceneState) {
        let sprite = CatSprite.render(state.catPose)
        let top = catGroundY - CatSprite.baselineRow
        let left = Int(state.catX.rounded()) - CatSprite.width / 2
        canvas.blit(sprite, x: left, y: top, flipped: state.catPose.facing < 0)
    }

    private static func drawParticles(_ canvas: inout Canvas, particles: [Particle]) {
        for particle in particles where particle.isAlive {
            let x = Int(particle.x.rounded())
            let y = Int(particle.y.rounded())
            switch particle.kind {
            case .heart:
                drawHeart(&canvas, x: x, y: y, faded: particle.progress > 0.6)
            case .zzz:
                PixelFont.draw("z", into: &canvas, x: x, y: y, scale: 1, color: RGB(hex: 0xB9C6F2))
            }
        }
    }

    private static func drawHeart(_ canvas: inout Canvas, x: Int, y: Int, faded: Bool) {
        let pink = faded ? RGB(hex: 0xC8577A) : RGB(hex: 0xFF6B8A)
        let light = faded ? RGB(hex: 0xD98AA1) : RGB(hex: 0xFFB3C2)
        if faded {
            canvas.fill(PixelRect(x: x, y: y + 1, width: 3, height: 1), color: pink)
            canvas.fill(PixelRect(x: x + 1, y: y, width: 1, height: 1), color: light)
            canvas.setPixel(x + 1, y + 2, color: pink)
        } else {
            canvas.setPixel(x, y, color: light)
            canvas.setPixel(x + 2, y, color: light)
            canvas.fill(PixelRect(x: x, y: y + 1, width: 3, height: 2), color: pink)
            canvas.setPixel(x + 1, y + 3, color: pink)
        }
    }

    // MARK: - Escape key

    private static func drawEscapeKey(_ canvas: inout Canvas, palette: Palette, pressed: Bool) {
        let rect = PixelRect(x: 6, y: 7, width: 40, height: 18)
        let border = palette.skyHorizon.mixed(with: .white, amount: 0.3)
        let fill = palette.skyTop
            .mixed(with: .black, amount: 0.55)
            .mixed(with: .white, amount: pressed ? 0.3 : 0.08)

        canvas.fillRounded(rect, radius: 4, color: border)
        canvas.fillRounded(
            PixelRect(x: rect.x + 1, y: rect.y + 1, width: rect.width - 2, height: rect.height - 2),
            radius: 3,
            color: fill
        )

        let textColor = border.mixed(with: .white, amount: 0.35)
        let textWidth = PixelFont.width(of: "esc", scale: 2)
        PixelFont.draw(
            "esc",
            into: &canvas,
            x: rect.x + (rect.width - textWidth) / 2,
            y: rect.y + 4,
            scale: 2,
            color: textColor
        )
    }

    private static let starColor = RGB(hex: 0xD8E2FF)
}

// MARK: - Deterministic scenery

private enum Environment {
    struct Star {
        let xFraction: Double
        let y: Int
        let phase: Double
        let brightness: Double
    }

    struct Blade {
        let xFraction: Double
        let height: Int
        let tint: Double
    }

    struct Flower {
        let xFraction: Double
        let warm: Bool
    }

    struct Firefly {
        let xFraction: Double
        let y: Int
        let phase: Double
    }

    struct Cloud {
        let xFraction: Double
        let y: Int
        let speed: Double
    }

    struct Pine {
        let xFraction: Double
    }

    static let stars: [Star] = {
        var rng = SplitMix64(seed: 0x5EED_51A2)
        return (0..<46).map { _ in
            Star(
                xFraction: rng.double(in: 0.01...0.99),
                y: rng.int(in: 1...15),
                phase: rng.double(in: 0...6.283),
                brightness: rng.double(in: 0.35...1)
            )
        }
    }()

    static let blades: [Blade] = {
        var rng = SplitMix64(seed: 0xB1A3_E500)
        return (0..<110).map { _ in
            Blade(
                xFraction: rng.double(in: 0.01...0.99),
                height: rng.int(in: 1...3),
                tint: rng.unitDouble()
            )
        }
    }()

    static let flowers: [Flower] = {
        var rng = SplitMix64(seed: 0xF10F_E200)
        return (0..<5).map { _ in
            Flower(xFraction: rng.double(in: 0.05...0.95), warm: rng.unitDouble() > 0.5)
        }
    }()

    static let fireflies: [Firefly] = {
        var rng = SplitMix64(seed: 0xF17E_0000)
        return (0..<9).map { _ in
            Firefly(
                xFraction: rng.double(in: 0.06...0.94),
                y: rng.int(in: 14...22),
                phase: rng.double(in: 0...6.283)
            )
        }
    }()

    static let clouds: [Cloud] = [
        Cloud(xFraction: 0.10, y: 6, speed: 2.2),
        Cloud(xFraction: 0.48, y: 9, speed: 1.5),
        Cloud(xFraction: 0.80, y: 5, speed: 2.8),
    ]

    static let pines: [Pine] = [
        Pine(xFraction: 0.64),
        Pine(xFraction: 0.72),
    ]
}
