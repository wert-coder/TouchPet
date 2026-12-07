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
    /// A tree shake triggered by a direct touch. `nil` on calm frames.
    public var canopyShake: CanopyShake?

    public init(
        width: Int = 1000,
        hour: Double = 12,
        time: Double = 0,
        showEscapeKey: Bool = false,
        escapePressed: Bool = false,
        canopyShake: CanopyShake? = nil
    ) {
        self.width = width
        self.hour = hour
        self.time = time
        self.showEscapeKey = showEscapeKey
        self.escapePressed = escapePressed
        self.canopyShake = canopyShake
    }
}

/// Composes one frame from the selected pack: shared sky, celestial body,
/// clouds, cat, particles, and escape key, plus the scene's own backdrop,
/// ground, ambience, and foreground.
public enum WorldRenderer {
    public static let barHeight = 30
    public static let groundTop = 24
    public static let catGroundY = 25
    public static let escapeRegionWidth = 52

    public static func render(
        state: SceneState,
        options: SceneOptions,
        selection: WorldSelection = .default
    ) -> Canvas {
        let width = max(1, options.width)
        var canvas = Canvas(width: width, height: barHeight)
        let palette = SceneCatalog.palette(for: selection.scene, hour: options.hour)
        let canopyOffset = CanopyBurst.swayOffset(options.canopyShake)

        drawSky(&canvas, palette: palette)
        drawStars(&canvas, palette: palette, time: options.time, width: width)
        drawCelestialBody(&canvas, palette: palette, hour: options.hour, width: width)
        drawClouds(&canvas, palette: palette, time: options.time, width: width)

        switch selection.scene {
        case .cherryMeadow:
            drawSkyBirds(&canvas, palette: palette, time: options.time, width: width)
            drawHills(&canvas, palette: palette, time: options.time, width: width)
            drawGround(&canvas, palette: palette, time: options.time, width: width)
            drawCherryTreeBase(&canvas, palette: palette, width: width)
            drawCherryTree(
                &canvas,
                palette: palette,
                time: options.time,
                width: width,
                shakeOffset: canopyOffset
            )
            drawBluebird(&canvas, palette: palette, time: options.time, width: width)
            drawButterfly(&canvas, palette: palette, time: options.time, width: width)
            drawBee(&canvas, palette: palette, time: options.time, width: width)
            drawDandelionSeeds(&canvas, palette: palette, time: options.time, width: width)
            drawFireflies(&canvas, palette: palette, time: options.time, width: width)

        case .autumnHollow:
            AutumnHollow.drawBackdrop(
                &canvas,
                palette: palette,
                time: options.time,
                width: width
            )
            AutumnHollow.drawGround(
                &canvas,
                palette: palette,
                time: options.time,
                width: width
            )
            AutumnHollow.drawTree(
                &canvas,
                palette: palette,
                time: options.time,
                width: width,
                shakeOffset: canopyOffset
            )
            drawFireflies(&canvas, palette: palette, time: options.time, width: width)

        case .snowfallPines:
            SnowfallPines.drawBackdrop(
                &canvas,
                palette: palette,
                time: options.time,
                width: width
            )
            SnowfallPines.drawGround(
                &canvas,
                palette: palette,
                time: options.time,
                width: width
            )

        case .seasideDusk:
            SeasideDusk.drawBackdrop(
                &canvas,
                palette: palette,
                time: options.time,
                width: width
            )
            SeasideDusk.drawGround(
                &canvas,
                palette: palette,
                time: options.time,
                width: width
            )
        }

        drawShadow(&canvas, palette: palette, catX: state.catX)
        drawCat(
            &canvas,
            state: state,
            character: PetCatalog.character(for: selection.character)
        )

        switch selection.scene {
        case .cherryMeadow:
            drawFallingPetals(&canvas, palette: palette, time: options.time, width: width)
            drawCherryCanopyBurst(
                &canvas,
                palette: palette,
                shake: options.canopyShake,
                width: width
            )
        case .autumnHollow:
            AutumnHollow.drawFallingLeaves(
                &canvas,
                palette: palette,
                time: options.time,
                width: width
            )
            AutumnHollow.drawCanopyBurst(
                &canvas,
                palette: palette,
                shake: options.canopyShake,
                width: width
            )
        case .snowfallPines:
            SnowfallPines.drawSnowfall(
                &canvas,
                palette: palette,
                time: options.time,
                width: width
            )
        case .seasideDusk:
            SeasideDusk.drawSpray(
                &canvas,
                palette: palette,
                time: options.time,
                width: width
            )
        }

        drawParticles(&canvas, palette: palette, particles: state.particles)

        switch selection.scene {
        case .cherryMeadow:
            drawForegroundGrass(&canvas, palette: palette, time: options.time, width: width)
        case .autumnHollow:
            AutumnHollow.drawForeground(
                &canvas,
                palette: palette,
                time: options.time,
                width: width
            )
        case .snowfallPines:
            SnowfallPines.drawForeground(
                &canvas,
                palette: palette,
                time: options.time,
                width: width
            )
        case .seasideDusk:
            SeasideDusk.drawForeground(
                &canvas,
                palette: palette,
                time: options.time,
                width: width
            )
        }

        if options.showEscapeKey {
            drawEscapeKey(&canvas, palette: palette, pressed: options.escapePressed)
        }

        return canvas
    }

    // MARK: - Sky

    /// A slow, layered breeze. Values stay in roughly `-1...1`; the different
    /// periods keep gusts from looking like a metronome.
    static func wind(at time: Double) -> Double {
        sin(time * 0.37 + 0.4) * 0.5
            + sin(time * 0.71 + 2.1) * 0.3
            + sin(time * 0.17 + 1.3) * 0.2
    }

    private static func treeX(for width: Int) -> Int {
        Int((Double(width) * Environment.cherryTree.xFraction).rounded())
    }

    /// The x span a tap can use to shake the scene's tree. The bar is
    /// one-dimensional, so this is only the canopy's horizontal footprint;
    /// `StageView` gives the cat and the Escape key priority inside it.
    public static func canopyHitRegion(
        for scene: SceneID,
        width: Int
    ) -> ClosedRange<Int>? {
        guard width > 0 else { return nil }

        let raw: ClosedRange<Int>
        switch scene {
        case .cherryMeadow:
            let x = treeX(for: width)
            raw = (x - treeTrunkX) ... (x - treeTrunkX + treeCanvasWidth - 1)
        case .autumnHollow:
            raw = AutumnHollow.canopyHitRegion(width: width)
        case .snowfallPines, .seasideDusk:
            return nil
        }

        let lower = max(0, raw.lowerBound)
        let upper = min(width - 1, raw.upperBound)
        return lower <= upper ? lower...upper : nil
    }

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
        let span = Double(width) + 180
        for cloud in Environment.clouds {
            let drift = time * cloud.speed
            let x = Int((cloud.xFraction * span + drift).truncatingRemainder(dividingBy: span) - 90)
            drawCloud(&canvas, x: x, y: cloud.y, scale: cloud.scale, palette: palette)
        }
    }

    /// A cloud built from overlapping puffs rather than one rounded slab:
    /// shadow along the flat base, three body lobes, and sunlit crests.
    private static func drawCloud(
        _ canvas: inout Canvas,
        x: Int,
        y: Int,
        scale: Double,
        palette: Palette
    ) {
        let s = max(0.7, scale)
        func px(_ value: Int) -> Int { Int((Double(value) * s).rounded()) }

        let shadow = palette.cloud
            .mixed(with: palette.skyMid, amount: 0.30)
            .mixed(with: .black, amount: 0.04)
        let body = palette.cloud
        let crest = palette.cloud
            .mixed(with: .white, amount: 0.45)
            .mixed(with: palette.skyHorizon, amount: 0.08)

        // Soft shadow tucked under the flat base.
        canvas.fillRounded(
            PixelRect(x: x + px(2), y: y + px(6), width: px(26), height: px(2)),
            radius: px(1),
            color: shadow
        )

        // Base and three lobes.
        canvas.fillRounded(
            PixelRect(x: x, y: y + px(3), width: px(29), height: px(4)),
            radius: px(2),
            color: body
        )
        canvas.fillEllipse(in: PixelRect(x: x + px(1), y: y + px(2), width: px(11), height: px(5)), color: body)
        canvas.fillEllipse(in: PixelRect(x: x + px(7), y: y, width: px(14), height: px(7)), color: body)
        canvas.fillEllipse(in: PixelRect(x: x + px(17), y: y + px(2), width: px(10), height: px(5)), color: body)

        // Sunlit tops.
        canvas.fillEllipse(in: PixelRect(x: x + px(3), y: y + px(2), width: px(6), height: px(2)), color: crest)
        canvas.fillEllipse(in: PixelRect(x: x + px(10), y: y + px(1), width: px(7), height: px(2)), color: crest)
        canvas.fillEllipse(in: PixelRect(x: x + px(19), y: y + px(3), width: px(5), height: px(2)), color: crest)

        // A couple of soft edges so the silhouette is not a perfect pill.
        canvas.blendPixel(x + px(1), y + px(6), color: shadow, amount: 0.6)
        canvas.blendPixel(x + px(28), y + px(6), color: shadow, amount: 0.6)
    }

    /// Three distant birds crossing the sky in a loose formation. They are a
    /// silhouette only, so they read as depth rather than detail.
    private static func drawSkyBirds(
        _ canvas: inout Canvas,
        palette: Palette,
        time: Double,
        width: Int
    ) {
        guard palette.nightness < 0.3 else { return }
        let color = palette.skyTop.mixed(with: .black, amount: 0.42)
        let span = Double(width) + 90

        for bird in Environment.skyBirds {
            let x = Int(
                (bird.phase + time * 5.5).truncatingRemainder(dividingBy: span) - 45
            )
            let y = bird.y + Int((sin(time * 0.55 + bird.phase) * 1.2).rounded())
            guard x >= 0, x + 2 < width else { continue }

            canvas.setPixel(x, y, color: color)
            canvas.setPixel(x + 1, y - 1, color: color)
            canvas.setPixel(x + 2, y, color: color)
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

    private static func drawHills(
        _ canvas: inout Canvas,
        palette: Palette,
        time: Double,
        width: Int
    ) {
        for x in 0..<width {
            let farTop = farHillTop(x: x)
            if farTop < groundTop {
                canvas.fill(PixelRect(x: x, y: farTop, width: 1, height: groundTop - farTop), color: palette.hillFar)
            }
        }

        for enemy in Environment.pines {
            drawPine(&canvas, x: Int(enemy.xFraction * Double(width)), palette: palette)
        }

        drawCottage(&canvas, palette: palette, time: time, width: width)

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

    /// A tiny cottage on the far hill. It gives the eye a second, distant
    /// destination and a warm window at night without competing with the cat.
    private static func drawCottage(
        _ canvas: inout Canvas,
        palette: Palette,
        time: Double,
        width: Int
    ) {
        let x = Int((Double(width) * Environment.cottage.xFraction).rounded())
        guard x > 12, x + 12 < width else { return }

        let base = farHillTop(x: x) + 2
        let top = base - 5
        let night = palette.nightness
        let wall = RGB(hex: 0xD8C4A4).mixed(with: palette.skyMid, amount: night * 0.46)
        let roof = RGB(hex: 0x8E4B4B).mixed(with: palette.skyMid, amount: night * 0.48)
        let trim = wall.mixed(with: .white, amount: 0.16)
        let window = night > 0.35
            ? RGB(hex: 0xFFD27A)
            : RGB(hex: 0x7C9AAE).mixed(with: palette.skyMid, amount: night * 0.4)

        canvas.fill(PixelRect(x: x - 6, y: top, width: 12, height: 5), color: wall)
        canvas.fill(PixelRect(x: x - 7, y: top - 1, width: 14, height: 1), color: roof)
        canvas.fill(PixelRect(x: x - 5, y: top - 2, width: 10, height: 1), color: roof)
        canvas.fill(PixelRect(x: x - 3, y: top - 3, width: 6, height: 1), color: roof)
        canvas.fill(PixelRect(x: x - 5, y: top, width: 2, height: 1), color: trim)
        canvas.fill(PixelRect(x: x + 2, y: top + 2, width: 2, height: 3), color: RGB(hex: 0x6B4A3B))
        canvas.fill(PixelRect(x: x - 3, y: top + 1, width: 2, height: 2), color: window)
        canvas.setPixel(x - 2, top + 1, color: window.mixed(with: .white, amount: 0.35))

        canvas.fill(PixelRect(x: x + 4, y: top - 5, width: 2, height: 3), color: roof)
        let smoke = palette.cloud.mixed(with: .white, amount: 0.12)
        for index in 0..<3 {
            let sx = x + 5 + Int((sin(time * 0.4 + Double(index) * 0.9) * 2).rounded())
            let sy = top - 6 - index * 2
            canvas.blendPixel(sx, sy, color: smoke, amount: 0.42 - Double(index) * 0.1)
        }
    }

    private static func drawGround(
        _ canvas: inout Canvas,
        palette: Palette,
        time: Double,
        width: Int
    ) {
        canvas.fill(
            PixelRect(x: 0, y: groundTop, width: width, height: barHeight - groundTop),
            color: palette.ground
        )
        canvas.fill(PixelRect(x: 0, y: groundTop, width: width, height: 1), color: palette.groundEdge)

        // Fine speckles keep the lawn from reading as one flat green block.
        for speck in Environment.speckles {
            let x = Int(speck.xFraction * Double(width))
            let y = groundTop + speck.yOffset
            let color = speck.tint > 0.5 ? palette.grass : palette.groundEdge
            canvas.blendPixel(x, y, color: color, amount: 0.12 + speck.tint * 0.18)
        }

        drawPond(&canvas, palette: palette, time: time, width: width)
        drawPath(&canvas, palette: palette, width: width)
        drawFence(&canvas, palette: palette, width: width)

        let breeze = wind(at: time)
        for bush in Environment.bushes {
            drawBush(&canvas, x: Int(bush.xFraction * Double(width)), bush: bush, palette: palette)
        }
        drawTallGrass(&canvas, palette: palette, time: time, width: width)
        for tuft in Environment.tufts {
            drawTuft(&canvas, x: Int(tuft.xFraction * Double(width)), tuft: tuft, breeze: breeze, time: time, palette: palette)
        }
        for flower in Environment.flowers {
            drawFlower(&canvas, x: Int(flower.xFraction * Double(width)), flower: flower, breeze: breeze, time: time, palette: palette)
        }
        drawFlowerClusters(&canvas, palette: palette, time: time, width: width)
        for rock in Environment.rocks {
            drawRock(&canvas, x: Int(rock.xFraction * Double(width)), rock: rock, palette: palette)
        }
        for mushroom in Environment.mushrooms {
            drawMushroom(&canvas, x: Int(mushroom.xFraction * Double(width)), mushroom: mushroom, palette: palette)
        }
        drawFallenLog(&canvas, palette: palette, width: width)
    }

    private static func drawTuft(
        _ canvas: inout Canvas,
        x: Int,
        tuft: Environment.Tuft,
        breeze: Double,
        time: Double,
        palette: Palette
    ) {
        for index in -1...1 {
            let height = max(1, tuft.height - abs(index))
            let bend = Int(
                (breeze * (0.5 + tuft.tint * 0.8)
                    + sin(time * 1.15 + tuft.phase + Double(index) * 0.7) * 0.35).rounded()
            )
            let topX = x + index + bend
            let color = palette.grass.mixed(with: .white, amount: 0.06 + tuft.tint * 0.12)
            canvas.drawLine(
                fromX: x + index,
                fromY: groundTop - 1,
                toX: topX,
                toY: groundTop - height,
                thickness: 1,
                color: color
            )
        }
    }

    private static func drawFlower(
        _ canvas: inout Canvas,
        x: Int,
        flower: Environment.Flower,
        breeze: Double,
        time: Double,
        palette: Palette
    ) {
        let sway = Int(
            (breeze * 0.8 + sin(time * 1.3 + flower.phase) * 0.4).rounded()
        )
        let topX = x + sway
        let topY = groundTop - flower.height
        let stemColor = palette.grass.mixed(with: .black, amount: 0.12)
        canvas.drawLine(fromX: x, fromY: groundTop - 1, toX: topX, toY: topY, thickness: 1, color: stemColor)

        let leafX = x + (flower.kind.rawValue.isMultiple(of: 2) ? 1 : -1)
        canvas.setPixel(leafX, groundTop - max(1, flower.height / 2), color: palette.grass.mixed(with: .white, amount: 0.08))

        let colors = flowerColors(for: flower.kind, palette: palette)
        if flower.height >= 3 {
            canvas.setPixel(topX, topY - 1, color: colors.petal)
            canvas.setPixel(topX - 1, topY, color: colors.petal)
            canvas.setPixel(topX + 1, topY, color: colors.petal)
            canvas.setPixel(topX, topY + 1, color: colors.petal)
            canvas.setPixel(topX, topY, color: colors.center)
        } else {
            canvas.setPixel(topX, topY, color: colors.petal)
        }
    }

    private static func flowerColors(
        for kind: Environment.FlowerKind,
        palette: Palette
    ) -> (petal: RGB, center: RGB) {
        let base: (RGB, RGB)
        switch kind {
        case .daisy: base = (RGB(hex: 0xFFF7F0), RGB(hex: 0xF4C24E))
        case .rose: base = (RGB(hex: 0xFFA8BE), RGB(hex: 0xFFE3A8))
        case .buttercup: base = (RGB(hex: 0xFFDF7A), RGB(hex: 0xE89A2C))
        case .lavender: base = (RGB(hex: 0xC9A8F0), RGB(hex: 0xFFF0C8))
        case .poppy: base = (RGB(hex: 0xF37B5E), RGB(hex: 0x3E2026))
        }
        let dim = palette.nightness * 0.5
        return (
            base.0.mixed(with: palette.skyMid, amount: dim),
            base.1.mixed(with: palette.skyMid, amount: dim)
        )
    }

    private static func drawBush(
        _ canvas: inout Canvas,
        x: Int,
        bush: Environment.Bush,
        palette: Palette
    ) {
        let dark = palette.hillNear.mixed(with: palette.ground, amount: 0.25)
        let light = palette.grass.mixed(with: .white, amount: 0.06)
        canvas.fillEllipse(
            in: PixelRect(x: x, y: groundTop - bush.height + 1, width: bush.width, height: bush.height),
            color: dark
        )
        canvas.fillEllipse(
            in: PixelRect(x: x + 1, y: groundTop - bush.height, width: bush.width - 2, height: bush.height - 1),
            color: light
        )
        if bush.flowers {
            let petals = flowerColors(for: .rose, palette: palette).petal
            canvas.setPixel(x + bush.width / 3, groundTop - bush.height + 1, color: petals)
            canvas.setPixel(x + bush.width - bush.width / 3, groundTop - bush.height + 2, color: petals)
        }
    }

    private static func drawRock(
        _ canvas: inout Canvas,
        x: Int,
        rock: Environment.Rock,
        palette: Palette
    ) {
        let stone = palette.hillFar.mixed(with: palette.ground, amount: 0.35)
        let top = palette.hillFar.mixed(with: .white, amount: 0.20)
        canvas.fillEllipse(
            in: PixelRect(x: x, y: groundTop - rock.height, width: rock.width, height: rock.height + 1),
            color: stone
        )
        canvas.setPixel(x + rock.width / 2, groundTop - rock.height, color: top)
    }

    private static func drawMushroom(
        _ canvas: inout Canvas,
        x: Int,
        mushroom: Environment.Mushroom,
        palette: Palette
    ) {
        let stem = RGB(hex: 0xF0DFC0).mixed(with: palette.skyMid, amount: palette.nightness * 0.45)
        let cap = RGB(hex: 0xD95B55).mixed(with: palette.skyMid, amount: palette.nightness * 0.45)
        let spot = RGB(hex: 0xFFE9DD).mixed(with: palette.skyMid, amount: palette.nightness * 0.4)
        canvas.fill(PixelRect(x: x, y: groundTop - 2, width: 1, height: 2), color: stem)
        canvas.fill(PixelRect(x: x - 1, y: groundTop - 3, width: 3, height: 1), color: cap)
        canvas.setPixel(x, groundTop - 4, color: cap)
        canvas.setPixel(x - 1, groundTop - 3, color: spot)
    }

    // MARK: - Living meadow

    /// A tiny koi pond tucked into the left bank, clear of the cat's roaming
    /// margin. Ripples and a slow koi flash keep it from reading as a decal.
    private static func drawPond(
        _ canvas: inout Canvas,
        palette: Palette,
        time: Double,
        width: Int
    ) {
        let x = Int((Double(width) * 0.052).rounded())
        let y = groundTop + 1
        guard x >= 3, x + 30 < width - 40 else { return }

        let night = palette.nightness
        let rim = palette.groundEdge.mixed(with: .black, amount: 0.22)
        let water = RGB(hex: 0x2F7488).mixed(with: palette.skyMid, amount: night * 0.5)
        let glint = RGB(hex: 0x9FE0DA).mixed(with: palette.skyMid, amount: night * 0.55)
        let pad = RGB(hex: 0x4F9B52).mixed(with: palette.skyMid, amount: night * 0.4)

        canvas.fillEllipse(
            in: PixelRect(x: x, y: y, width: 30, height: 4),
            color: rim
        )
        canvas.fillEllipse(
            in: PixelRect(x: x + 1, y: y, width: 28, height: 3),
            color: water
        )
        canvas.fill(PixelRect(x: x + 7, y: y + 1, width: 7, height: 1), color: glint)
        let ripple = Int((time * 2.2).truncatingRemainder(dividingBy: 17))
        canvas.blendPixel(x + 5 + ripple, y + 2, color: glint, amount: 0.5)

        // Two lily pads and a koi drifting beneath them.
        canvas.fill(PixelRect(x: x + 5, y: y + 2, width: 3, height: 1), color: pad)
        canvas.setPixel(x + 6, y + 1, color: pad)
        canvas.fill(PixelRect(x: x + 20, y: y + 1, width: 2, height: 1), color: pad)
        let koiX = x + 12 + Int((sin(time * 0.8) * 4).rounded())
        canvas.setPixel(
            koiX,
            y + 2,
            color: RGB(hex: 0xFFB05A).mixed(with: palette.skyMid, amount: night * 0.45)
        )

        // Reeds lean over the left lip.
        let reed = palette.grass.mixed(with: .black, amount: 0.24)
        canvas.drawLine(fromX: x + 2, fromY: y, toX: x + 1, toY: y - 3, thickness: 1, color: reed)
        canvas.drawLine(fromX: x + 4, fromY: y, toX: x + 4, toY: y - 4, thickness: 1, color: reed)
        canvas.setPixel(x + 1, y - 3, color: RGB(hex: 0x7A5A3C))
    }

    /// Warm stepping stones that curl toward the cottage on the hill. They are
    /// deliberately flat so the cat can stand on them without visual noise.
    private static func drawPath(
        _ canvas: inout Canvas,
        palette: Palette,
        width: Int
    ) {
        let startX = Int((Double(width) * 0.24).rounded())
        let endX = Int((Double(width) * 0.39).rounded())
        guard endX - startX > 8 else { return }

        let stone = palette.ground.mixed(with: .white, amount: 0.18)
        let edge = palette.ground.mixed(with: .black, amount: 0.16)
        for index in 0..<8 {
            let t = Double(index) / 7
            let x = startX + Int((Double(endX - startX) * t).rounded())
            let y = groundTop + 4 - Int((t * 2).rounded())
            canvas.fill(PixelRect(x: x, y: y, width: 3, height: 1), color: stone)
            canvas.setPixel(x + 3, y, color: edge)
            if index.isMultiple(of: 2) {
                canvas.setPixel(x + 1, y - 1, color: stone)
            }
        }
    }

    /// A low split-rail fence between the flowers and the cherry tree. It hosts
    /// the bluebird in the morning and gives the eye a middle distance.
    private static func drawFence(
        _ canvas: inout Canvas,
        palette: Palette,
        width: Int
    ) {
        let start = Int((Double(width) * 0.69).rounded())
        let end = Int((Double(width) * 0.77).rounded())
        guard end - start >= 12 else { return }

        let night = palette.nightness
        let wood = RGB(hex: 0xA9774F).mixed(with: palette.skyMid, amount: night * 0.45)
        let light = RGB(hex: 0xC9976B).mixed(with: palette.skyMid, amount: night * 0.45)
        let top = groundTop - 5

        canvas.fill(PixelRect(x: start, y: top + 2, width: end - start + 1, height: 1), color: wood)
        canvas.fill(PixelRect(x: start, y: top + 4, width: end - start + 1, height: 1), color: wood)
        canvas.fill(PixelRect(x: start, y: top + 2, width: end - start + 1, height: 1), color: light)

        let gap = max(2, (end - start) / 4)
        for index in 0...4 {
            let x = min(end, start + index * gap)
            canvas.fill(PixelRect(x: x, y: top, width: 1, height: 5), color: wood)
            canvas.setPixel(x, top, color: light)
        }
    }

    private static func drawTallGrass(
        _ canvas: inout Canvas,
        palette: Palette,
        time: Double,
        width: Int
    ) {
        let breeze = wind(at: time)
        let base = palette.grass.mixed(with: .black, amount: 0.2)
        let tip = palette.grass.mixed(with: .white, amount: 0.12)

        for clump in Environment.tallGrass {
            let x = Int((clump.xFraction * Double(width)).rounded())
            for blade in 0..<clump.blades {
                let offset = blade - clump.blades / 2
                let height = max(2, clump.height - abs(offset))
                let bend = Int(
                    (breeze * 0.8
                        + sin(time * 0.9 + clump.phase + Double(blade) * 0.6) * 0.6
                    ).rounded()
                )
                let topX = x + offset + bend
                let topY = groundTop - height
                canvas.drawLine(
                    fromX: x + offset,
                    fromY: groundTop - 1,
                    toX: topX,
                    toY: topY,
                    thickness: 1,
                    color: base
                )
                if height > 3 {
                    canvas.setPixel(topX, topY, color: tip)
                }
            }
        }
    }

    /// Dense little flower patches between the tall grass. They use the same
    /// species as the single stems but sit lower, so the meadow reads as a bed
    /// rather than a row of lollipops.
    private static func drawFlowerClusters(
        _ canvas: inout Canvas,
        palette: Palette,
        time: Double,
        width: Int
    ) {
        let stemColor = palette.grass.mixed(with: .black, amount: 0.14)
        for cluster in Environment.flowerClusters {
            let baseX = Int((cluster.xFraction * Double(width)).rounded())
            let colors = flowerColors(for: cluster.kind, palette: palette)
            let spacing = max(3, cluster.spread)
            for index in 0..<cluster.count {
                let offset = (index - cluster.count / 2) * spacing
                let sway = Int(
                    (sin(time * 1.1 + cluster.phase + Double(index) * 0.9) * 0.8).rounded()
                )
                let x = baseX + offset
                let topY = groundTop - 2 - (index % 2)
                canvas.drawLine(
                    fromX: x,
                    fromY: groundTop - 1,
                    toX: x + sway,
                    toY: topY,
                    thickness: 1,
                    color: stemColor
                )
                canvas.fill(PixelRect(x: x + sway - 1, y: topY - 1, width: 3, height: 1), color: colors.petal)
                canvas.setPixel(x + sway, topY - 1, color: colors.center)
                canvas.setPixel(x + sway, topY, color: colors.petal)
            }
        }
    }

    /// A mossy fallen log on the right, half in the cat's roaming space. It is
    /// background only; the cat draws over it, so it never blocks the pet area.
    private static func drawFallenLog(
        _ canvas: inout Canvas,
        palette: Palette,
        width: Int
    ) {
        let x = Int((Double(width) * Environment.fallenLog.xFraction).rounded())
        let logWidth = Environment.fallenLog.width
        guard x > 8, x + logWidth < width - 2 else { return }

        let night = palette.nightness
        let bark = RGB(hex: 0x81543B).mixed(with: palette.skyMid, amount: night * 0.42)
        let barkDark = RGB(hex: 0x5F3B2B).mixed(with: palette.skyMid, amount: night * 0.42)
        let barkLight = RGB(hex: 0xA57452).mixed(with: palette.skyMid, amount: night * 0.42)
        let moss = RGB(hex: 0x5F9A50).mixed(with: palette.skyMid, amount: night * 0.4)
        let y = groundTop

        canvas.fillEllipse(
            in: PixelRect(x: x + 2, y: y + 3, width: logWidth - 4, height: 1),
            color: palette.ground.mixed(with: .black, amount: 0.24)
        )
        canvas.fillRounded(
            PixelRect(x: x, y: y, width: logWidth, height: 3),
            radius: 1,
            color: bark
        )
        canvas.fill(PixelRect(x: x + 2, y: y, width: logWidth - 6, height: 1), color: barkLight)
        canvas.fill(PixelRect(x: x + 4, y: y + 1, width: 2, height: 1), color: barkDark)
        canvas.fill(PixelRect(x: x + 12, y: y + 2, width: 4, height: 1), color: barkDark)

        // End grain and a mossy cap.
        canvas.fill(PixelRect(x: x + logWidth - 3, y: y, width: 3, height: 3), color: barkDark)
        canvas.setPixel(x + logWidth - 2, y + 1, color: barkLight)
        canvas.fill(PixelRect(x: x + 3, y: y - 1, width: 5, height: 1), color: moss)
        canvas.setPixel(x + 10, y - 1, color: moss)
        canvas.setPixel(x + logWidth - 5, y, color: moss)

        // A little branch stub with a leaf.
        canvas.setPixel(x + 7, y - 1, color: barkDark)
        canvas.setPixel(x + 7, y - 2, color: barkDark)
        canvas.setPixel(x + 8, y - 3, color: palette.grass.mixed(with: .white, amount: 0.08))

        // Two mushrooms and a snail make the log a tiny habitat of its own.
        let stem = RGB(hex: 0xF0DFC0).mixed(with: palette.skyMid, amount: night * 0.45)
        let cap = RGB(hex: 0xD95B55).mixed(with: palette.skyMid, amount: night * 0.45)
        canvas.fill(PixelRect(x: x + 4, y: y - 1, width: 1, height: 1), color: stem)
        canvas.fill(PixelRect(x: x + 3, y: y - 2, width: 3, height: 1), color: cap)
        canvas.setPixel(x + 4, y - 3, color: cap)
        canvas.fill(PixelRect(x: x + 10, y: y - 1, width: 1, height: 1), color: stem)
        canvas.fill(PixelRect(x: x + 9, y: y - 2, width: 2, height: 1), color: cap)

        let shell = RGB(hex: 0xD9A24E).mixed(with: palette.skyMid, amount: night * 0.42)
        let shellDark = RGB(hex: 0x9A672F).mixed(with: palette.skyMid, amount: night * 0.42)
        let snail = RGB(hex: 0xE8D3B4).mixed(with: palette.skyMid, amount: night * 0.42)
        canvas.fill(PixelRect(x: x + 16, y: y - 1, width: 4, height: 1), color: snail)
        canvas.fill(PixelRect(x: x + 18, y: y - 3, width: 3, height: 2), color: shell)
        canvas.setPixel(x + 19, y - 2, color: shellDark)
        canvas.setPixel(x + 20, y - 4, color: shellDark)
    }

    private static func fencePostX(width: Int, index: Int) -> Int {
        let start = Int((Double(width) * 0.69).rounded())
        let end = Int((Double(width) * 0.77).rounded())
        let gap = max(2, (end - start) / 4)
        return min(end, start + index * gap)
    }

    /// A bluebird on the fence: the one warm-blue accent that moves. It only
    /// appears in daylight, when its color can sing against the meadow.
    private static func drawBluebird(
        _ canvas: inout Canvas,
        palette: Palette,
        time: Double,
        width: Int
    ) {
        guard palette.nightness < 0.35 else { return }
        let x = fencePostX(width: width, index: 1)
        let y = groundTop - 8 + Int((sin(time * 0.7) * 0.4).rounded())

        let back = RGB(hex: 0x4C83C4)
        let wing = RGB(hex: 0x35629E)
        let chest = RGB(hex: 0xE8A06A)
        let beak = RGB(hex: 0xE7B84F)

        canvas.fill(PixelRect(x: x, y: y, width: 2, height: 1), color: back)
        canvas.fill(PixelRect(x: x - 1, y: y + 1, width: 4, height: 2), color: back)
        canvas.setPixel(x + 2, y + 1, color: chest)
        canvas.setPixel(x + 3, y + 1, color: beak)
        canvas.setPixel(x + 1, y + 1, color: RGB(hex: 0x1F2A3A))
        canvas.setPixel(x, y + 2, color: wing)
        canvas.setPixel(x - 2, y + 2, color: wing)
        canvas.setPixel(x - 1, y + 2, color: wing)
        canvas.setPixel(x, y + 3, color: beak)
        canvas.setPixel(x + 1, y + 3, color: beak)
    }

    private static func drawButterfly(
        _ canvas: inout Canvas,
        palette: Palette,
        time: Double,
        width: Int
    ) {
        guard palette.nightness < 0.4 else { return }
        let x = Int((Double(width) * 0.44).rounded()) + Int((sin(time * 0.42 + 0.6) * 16).rounded())
        let y = groundTop - 7 + Int((sin(time * 0.85 + 1.2) * 2).rounded())
        guard x > 2, x < width - 2 else { return }

        let petal = RGB(hex: 0xFFD36E).mixed(with: palette.skyMid, amount: palette.nightness * 0.4)
        let edge = RGB(hex: 0xE08A4C).mixed(with: palette.skyMid, amount: palette.nightness * 0.4)
        let open = sin(time * 8.5) > 0

        canvas.setPixel(x, y, color: RGB(hex: 0x3B2B28))
        canvas.setPixel(x - 1, y, color: petal)
        canvas.setPixel(x + 1, y, color: petal)
        if open {
            canvas.setPixel(x - 1, y - 1, color: edge)
            canvas.setPixel(x + 1, y - 1, color: edge)
        } else {
            canvas.setPixel(x - 1, y + 1, color: edge)
            canvas.setPixel(x + 1, y + 1, color: edge)
        }
    }

    private static func drawBee(
        _ canvas: inout Canvas,
        palette: Palette,
        time: Double,
        width: Int
    ) {
        guard palette.nightness < 0.35 else { return }
        let x = Int((Double(width) * 0.55).rounded()) + Int((sin(time * 0.8 + 2.2) * 10).rounded())
        let y = groundTop - 6 + Int((cos(time * 1.3) * 1.4).rounded())
        guard x > 1, x < width - 2 else { return }

        let body = RGB(hex: 0xF2C14E)
        canvas.setPixel(x, y, color: body)
        canvas.setPixel(x + 1, y, color: RGB(hex: 0x3A2A20))
        canvas.blendPixel(x, y - 1, color: .white, amount: 0.55)
        canvas.blendPixel(x + 1, y - 1, color: .white, amount: 0.35)
    }

    /// Dandelion fluff drifting across the whole meadow. A very quiet layer
    /// that rewards looking closely without pulling attention from the cat.
    private static func drawDandelionSeeds(
        _ canvas: inout Canvas,
        palette: Palette,
        time: Double,
        width: Int
    ) {
        guard palette.nightness < 0.5 else { return }
        let fluff = palette.cloud.mixed(with: .white, amount: 0.55)
        let stem = fluff.mixed(with: palette.skyMid, amount: 0.28)

        for seed in Environment.dandelionSeeds {
            let travel = (seed.xFraction + time * seed.speed).truncatingRemainder(dividingBy: 1)
            let x = Int((travel * Double(width)).rounded())
            let baseY = 5 + Int((seed.phase * 11).rounded())
            let y = baseY + Int((sin(time * seed.sway + seed.phase * 6.28) * 1.4).rounded())
            guard x > 1, x < width - 2 else { continue }

            canvas.blendPixel(x, y, color: fluff, amount: 0.8)
            canvas.blendPixel(x - 1, y, color: fluff, amount: 0.34)
            canvas.blendPixel(x + 1, y, color: fluff, amount: 0.34)
            canvas.blendPixel(x, y + 1, color: stem, amount: 0.4)
        }
    }

    /// A few blades in the nearest plane, drawn after the cat but kept below
    /// the paws so the petting target stays clean.
    private static func drawForegroundGrass(
        _ canvas: inout Canvas,
        palette: Palette,
        time: Double,
        width: Int
    ) {
        let color = palette.grass.mixed(with: .black, amount: 0.3)
        let light = color.mixed(with: .white, amount: 0.14)
        let clumps: [(fraction: Double, height: Int, phase: Double)] = [
            (0.03, 3, 0.4),
            (0.11, 2, 1.7),
            (0.30, 3, 2.9),
            (0.49, 2, 4.2),
            (0.65, 3, 5.1),
            (0.84, 2, 0.9),
            (0.97, 3, 3.6),
        ]

        for clump in clumps {
            let x = Int((clump.fraction * Double(width)).rounded())
            let bend = Int(
                (sin(time * 1.2 + clump.phase) * 0.8
                    + sin(time * 0.37 + 0.4) * 0.4
                ).rounded()
            )
            canvas.drawLine(
                fromX: x,
                fromY: barHeight - 1,
                toX: x + bend,
                toY: barHeight - clump.height,
                thickness: 1,
                color: color
            )
            canvas.setPixel(x + bend, barHeight - clump.height, color: light)
        }
    }

    // MARK: - Cherry tree

    /// The tree is drawn into its own canvas so it can sway without moving the
    /// meadow. The trunk sits at `treeTrunkX`; the canopy reaches much further
    /// left than right, like a cherry tree leaning out of the wind.
    private static let treeCanvasWidth = 92
    private static let treeCanvasHeight = 25
    private static let treeTrunkX = 64

    private static func drawCherryTreeBase(
        _ canvas: inout Canvas,
        palette: Palette,
        width: Int
    ) {
        let x = treeX(for: width)
        let shadow = palette.ground.mixed(with: .black, amount: 0.28)
        canvas.fillEllipse(
            in: PixelRect(x: x - 22, y: groundTop, width: 44, height: 3),
            color: shadow
        )

        let tones = blossomTones(palette: palette)
        for petal in Environment.fallenPetals {
            let px = x + petal.dx
            let py = groundTop + petal.dy
            canvas.blendPixel(px, py, color: tones[petal.tone], amount: 0.88)
            if petal.wide {
                canvas.blendPixel(px + 1, py, color: tones[(petal.tone + 1) % tones.count], amount: 0.55)
            }
        }
    }

    private static func drawCherryTree(
        _ canvas: inout Canvas,
        palette: Palette,
        time: Double,
        width: Int,
        shakeOffset: Int = 0
    ) {
        let x = treeX(for: width)
        let sway = Int((wind(at: time) * 2.2).rounded()) + shakeOffset
        let night = palette.nightness

        var tree = Canvas(width: treeCanvasWidth, height: treeCanvasHeight)
        let bark = RGB(hex: 0x6B4A3B).mixed(with: .black, amount: 0.10 + night * 0.45)
        let barkLight = RGB(hex: 0x936C56).mixed(with: .black, amount: 0.08 + night * 0.45)
        let barkDark = RGB(hex: 0x493029).mixed(with: .black, amount: 0.06 + night * 0.45)
        let mix = palette.skyMid
        let blossomDeep = RGB(hex: 0xB85C7D).mixed(with: mix, amount: night * 0.52)
        let blossomShadow = RGB(hex: 0xD97C9B).mixed(with: mix, amount: night * 0.52)
        let blossom = RGB(hex: 0xF2A0B8).mixed(with: mix, amount: night * 0.50)
        let blossomLight = RGB(hex: 0xFFC9D8).mixed(with: mix, amount: night * 0.48)
        let blossomHighlight = RGB(hex: 0xFFE6EE).mixed(with: mix, amount: 0.20 + night * 0.40)

        // A slim, slightly leaning trunk with a root flare.
        tree.fill(PixelRect(x: 60, y: 23, width: 3, height: 1), color: bark)
        tree.fill(PixelRect(x: 68, y: 23, width: 3, height: 1), color: bark)
        tree.fill(PixelRect(x: 61, y: 22, width: 8, height: 2), color: bark)
        tree.fill(PixelRect(x: 62, y: 19, width: 6, height: 4), color: bark)
        tree.fill(PixelRect(x: 63, y: 14, width: 5, height: 6), color: bark)
        tree.fill(PixelRect(x: 64, y: 15, width: 1, height: 6), color: barkLight)
        tree.setPixel(66, 20, color: barkDark)
        tree.setPixel(65, 22, color: barkDark)
        tree.setPixel(64, 17, color: barkDark)

        /// Branches bend with the breeze, but the trunk stays put.
        func branch(_ x0: Int, _ y0: Int, _ x1: Int, _ y1: Int, thickness: Int) {
            let bend = x1 < 58 || x1 > 70 ? sway : sway / 2
            tree.drawLine(
                fromX: x0 + bend / 2,
                fromY: y0,
                toX: x1 + bend,
                toY: y1,
                thickness: thickness,
                color: bark
            )
        }

        // One long limb droops far left; the right limb is short and high.
        branch(65, 15, 48, 13, thickness: 2)
        branch(48, 13, 30, 13, thickness: 2)
        branch(30, 13, 12, 14, thickness: 1)
        branch(12, 14, 2, 16, thickness: 1)
        branch(48, 13, 38, 7, thickness: 1)
        branch(30, 13, 22, 8, thickness: 1)
        branch(20, 14, 12, 9, thickness: 1)

        branch(64, 14, 60, 8, thickness: 2)
        branch(60, 8, 54, 3, thickness: 1)
        branch(60, 8, 68, 4, thickness: 1)
        branch(54, 3, 49, 1, thickness: 1)

        branch(65, 14, 77, 11, thickness: 2)
        branch(77, 11, 87, 11, thickness: 1)
        branch(77, 11, 81, 6, thickness: 1)

        struct Puff {
            let x: Int
            let y: Int
            let rx: Int
            let ry: Int
        }

        // The crown is a set of overlapping clumps rather than one solid cap.
        // Each clump is lit from the top-left and has its own dark underside,
        // which gives the blossom texture at Touch Bar scale.
        let backPuffs = [
            Puff(x: 6, y: 13, rx: 3, ry: 2),
            Puff(x: 14, y: 11, rx: 4, ry: 3),
            Puff(x: 22, y: 10, rx: 4, ry: 3),
            Puff(x: 30, y: 9, rx: 4, ry: 3),
            Puff(x: 38, y: 8, rx: 4, ry: 2),
            Puff(x: 48, y: 7, rx: 4, ry: 2),
            Puff(x: 55, y: 6, rx: 4, ry: 2),
            Puff(x: 63, y: 7, rx: 4, ry: 2),
            Puff(x: 70, y: 7, rx: 4, ry: 2),
            Puff(x: 77, y: 8, rx: 4, ry: 2),
            Puff(x: 84, y: 10, rx: 3, ry: 2),
            Puff(x: 17, y: 15, rx: 2, ry: 2),
            Puff(x: 26, y: 14, rx: 3, ry: 2),
            Puff(x: 34, y: 13, rx: 3, ry: 2),
        ]

        let frontPuffs = [
            Puff(x: 2, y: 12, rx: 2, ry: 2),
            Puff(x: 7, y: 10, rx: 3, ry: 2),
            Puff(x: 12, y: 9, rx: 4, ry: 3),
            Puff(x: 18, y: 8, rx: 4, ry: 3),
            Puff(x: 24, y: 8, rx: 4, ry: 3),
            Puff(x: 31, y: 7, rx: 4, ry: 3),
            Puff(x: 38, y: 6, rx: 4, ry: 3),
            Puff(x: 48, y: 2, rx: 3, ry: 2),
            Puff(x: 54, y: 1, rx: 4, ry: 2),
            Puff(x: 60, y: 1, rx: 5, ry: 3),
            Puff(x: 67, y: 3, rx: 4, ry: 3),
            Puff(x: 73, y: 5, rx: 4, ry: 3),
            Puff(x: 80, y: 5, rx: 4, ry: 3),
            Puff(x: 86, y: 8, rx: 3, ry: 2),
            Puff(x: 9, y: 14, rx: 2, ry: 2),
            Puff(x: 15, y: 13, rx: 3, ry: 2),
            Puff(x: 23, y: 12, rx: 3, ry: 2),
            Puff(x: 31, y: 11, rx: 3, ry: 2),
            Puff(x: 40, y: 10, rx: 3, ry: 2),
            Puff(x: 56, y: 8, rx: 4, ry: 2),
            Puff(x: 64, y: 8, rx: 4, ry: 2),
            Puff(x: 71, y: 9, rx: 4, ry: 2),
            Puff(x: 78, y: 10, rx: 3, ry: 2),
            Puff(x: 35, y: 4, rx: 3, ry: 2),
        ]

        func drawPuff(_ puff: Puff, front: Bool) {
            let cx = puff.x + sway
            let cy = puff.y
            let rx = puff.rx
            let ry = puff.ry
            tree.fillEllipse(
                in: PixelRect(x: cx - rx + 1, y: cy - ry + 1, width: rx * 2, height: ry * 2),
                color: blossomDeep
            )
            tree.fillEllipse(
                in: PixelRect(x: cx - rx, y: cy - ry, width: rx * 2, height: ry * 2),
                color: blossom
            )
            tree.fillEllipse(
                in: PixelRect(x: cx - rx + 2, y: cy - ry + 1, width: max(1, rx * 2 - 4), height: max(1, ry * 2 - 2)),
                color: blossomLight
            )
            tree.setPixel(cx - rx + 1, cy - ry + 1, color: blossomHighlight)
            tree.setPixel(cx + 1, cy - ry + 1, color: blossomHighlight)
            tree.setPixel(cx + rx - 1, cy - ry + 1, color: blossomHighlight)
            tree.setPixel(cx - 1, cy - ry, color: blossomHighlight)
            tree.setPixel(cx - rx + 2, cy + ry - 1, color: blossomShadow)
            tree.setPixel(cx + rx - 2, cy + ry - 1, color: blossomShadow)
            tree.setPixel(cx + 2, cy + ry - 1, color: blossomShadow)
            if front {
                tree.erasePixel(cx - rx + 1, cy)
                tree.erasePixel(cx + rx - 2, cy - 1)
            }
        }

        for puff in backPuffs {
            drawPuff(puff, front: false)
        }
        for puff in frontPuffs {
            drawPuff(puff, front: true)
        }

        // A few twigs sit in front of the blossom so the eye can still follow
        // the branch structure through the canopy.
        for (x0, y0, x1, y1) in [
            (34, 9, 26, 4),
            (58, 9, 54, 4),
            (74, 5, 82, 5),
            (67, 11, 73, 7),
            (20, 11, 16, 13),
        ] {
            tree.drawLine(
                fromX: x0 + sway,
                fromY: y0,
                toX: x1 + sway,
                toY: y1,
                thickness: 1,
                color: bark
            )
        }

        // Loose buds just past the silhouette, as if the wind had caught them.
        for (bx, by) in [(0, 11), (10, 6), (33, 1), (47, 0), (75, 2), (89, 7)] {
            tree.setPixel(bx + sway, by, color: blossom)
            tree.setPixel(bx + sway + 1, by, color: blossomLight)
        }

        canvas.blit(tree, x: x - treeTrunkX, y: 0)
    }

    private static func blossomTones(palette: Palette) -> [RGB] {
        let night = palette.nightness * 0.55
        return [
            RGB(hex: 0xFFD9E4).mixed(with: palette.skyMid, amount: night),
            RGB(hex: 0xF3A4BD).mixed(with: palette.skyMid, amount: night),
            RGB(hex: 0xD97C9B).mixed(with: palette.skyMid, amount: night),
        ]
    }

    private static func drawCherryCanopyBurst(
        _ canvas: inout Canvas,
        palette: Palette,
        shake: CanopyShake?,
        width: Int
    ) {
        let x = treeX(for: width)
        CanopyBurst.draw(
            &canvas,
            style: .blossom,
            palette: palette,
            shake: shake,
            originX: x - treeTrunkX,
            canopyWidth: treeCanvasWidth,
            canopyTop: 0,
            canopyBottom: 16
        )
    }

    private static func drawFallingPetals(
        _ canvas: inout Canvas,
        palette: Palette,
        time: Double,
        width: Int
    ) {
        let x = treeX(for: width)
        let breeze = wind(at: time)
        let tones = blossomTones(palette: palette)

        for petal in Environment.fallingPetals {
            let cycle = time * petal.speed + petal.phase
            let progress = cycle - floor(cycle)
            guard progress < 0.95 else { continue }

            let startX = Double(x) + petal.offsetX + breeze * 2
            let startY = petal.startY
            let endY = Double(groundTop - 1)
            let fall = startY + (endY - startY) * progress
            let bob = sin(time * petal.flutterSpeed * 0.7 + petal.phase * 6.28) * 1.1
            let flutter = sin(time * petal.flutterSpeed + petal.phase * 6.28) * petal.flutter
            let drift = breeze * pow(progress, 1.4) * 58 * petal.drift
            let px = Int((startX + flutter + drift).rounded())
            let py = Int((fall + bob).rounded())
            let fade = min(1.0, progress * 12, (0.95 - progress) * 16)
            let turn = 0.5 + 0.5 * abs(sin(time * petal.spinSpeed + petal.phase * 9))

            canvas.blendPixel(px, py, color: tones[petal.tone], amount: max(0.14, fade))
            if petal.wide {
                canvas.blendPixel(
                    px + 1,
                    py,
                    color: tones[(petal.tone + 1) % tones.count],
                    amount: max(0.10, fade * 0.8 * turn)
                )
            }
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
            in: PixelRect(x: Int(catX) - 13, y: groundTop, width: 26, height: 3),
            color: color
        )
    }

    private static func drawCat(
        _ canvas: inout Canvas,
        state: SceneState,
        character: PetCharacter
    ) {
        let sprite = PetSprite.render(state.catPose, character: character)
        let top = catGroundY - CatSprite.baselineRow
        let left = Int(state.catX.rounded()) - CatSprite.width / 2
        canvas.blit(sprite, x: left, y: top, flipped: state.catPose.facing < 0)
    }

    private static func drawParticles(
        _ canvas: inout Canvas,
        palette: Palette,
        particles: [Particle]
    ) {
        for particle in particles where particle.isAlive {
            let x = Int(particle.x.rounded())
            let y = Int(particle.y.rounded())
            switch particle.kind {
            case .heart:
                drawHeart(&canvas, x: x, y: y, faded: particle.progress > 0.6)
            case .zzz:
                PixelFont.draw("z", into: &canvas, x: x, y: y, scale: 1, color: RGB(hex: 0xB9C6F2))
            case .dust:
                let color = RGB(hex: 0xD9C7A6)
                    .mixed(with: palette.skyMid, amount: palette.nightness * 0.55)
                let fade = 1 - particle.progress
                canvas.blendPixel(x, y, color: color, amount: 0.4 + fade * 0.45)
                canvas.blendPixel(x, y - 1, color: color, amount: fade * 0.22)
                if particle.progress < 0.5 {
                    canvas.blendPixel(x + 1, y, color: color, amount: fade * 0.34)
                }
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

    struct Tuft {
        let xFraction: Double
        let height: Int
        let tint: Double
        let phase: Double
    }

    enum FlowerKind: Int, CaseIterable {
        case daisy
        case rose
        case buttercup
        case lavender
        case poppy
    }

    struct Flower {
        let xFraction: Double
        let kind: FlowerKind
        let height: Int
        let phase: Double
    }

    struct Speck {
        let xFraction: Double
        let yOffset: Int
        let tint: Double
    }

    struct Rock {
        let xFraction: Double
        let width: Int
        let height: Int
    }

    struct Mushroom {
        let xFraction: Double
    }

    struct Bush {
        let xFraction: Double
        let width: Int
        let height: Int
        let flowers: Bool
    }

    struct FallingPetal {
        let offsetX: Double
        let startY: Double
        let phase: Double
        let speed: Double
        let drift: Double
        let flutter: Double
        let flutterSpeed: Double
        let spinSpeed: Double
        let tone: Int
        let wide: Bool
    }

    struct GroundPetal {
        let dx: Int
        let dy: Int
        let tone: Int
        let wide: Bool
    }

    struct CherryTree {
        let xFraction: Double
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
        let scale: Double
    }

    struct Pine {
        let xFraction: Double
    }

    struct TallGrass {
        let xFraction: Double
        let blades: Int
        let height: Int
        let phase: Double
    }

    struct FlowerCluster {
        let xFraction: Double
        let count: Int
        let kind: FlowerKind
        let spread: Int
        let phase: Double
    }

    struct SkyBird {
        let phase: Double
        let y: Int
    }

    struct DandelionSeed {
        let xFraction: Double
        let phase: Double
        let speed: Double
        let drift: Double
        let sway: Double
    }

    struct Cottage {
        let xFraction: Double
    }

    struct FallenLog {
        let xFraction: Double
        let width: Int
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

    static let tufts: [Tuft] = {
        var rng = SplitMix64(seed: 0xB1A3_E500)
        return (0..<42).map { _ in
            Tuft(
                xFraction: rng.double(in: 0.015...0.985),
                height: rng.int(in: 2...4),
                tint: rng.unitDouble(),
                phase: rng.double(in: 0...6.283)
            )
        }
    }()

    static let flowers: [Flower] = {
        var rng = SplitMix64(seed: 0xF10F_E200)
        return (0..<22).map { _ in
            Flower(
                xFraction: rng.double(in: 0.03...0.97),
                kind: FlowerKind(rawValue: rng.int(in: 0...4)) ?? .daisy,
                height: rng.int(in: 3...5),
                phase: rng.double(in: 0...6.283)
            )
        }
    }()

    static let speckles: [Speck] = {
        var rng = SplitMix64(seed: 0x5EED_6A11)
        return (0..<90).map { _ in
            Speck(
                xFraction: rng.double(in: 0.01...0.99),
                yOffset: rng.int(in: 1...5),
                tint: rng.unitDouble()
            )
        }
    }()

    static let rocks: [Rock] = [
        Rock(xFraction: 0.09, width: 4, height: 2),
        Rock(xFraction: 0.37, width: 3, height: 2),
        Rock(xFraction: 0.61, width: 5, height: 2),
        Rock(xFraction: 0.92, width: 3, height: 1),
    ]

    static let mushrooms: [Mushroom] = [
        Mushroom(xFraction: 0.86),
        Mushroom(xFraction: 0.79),
        Mushroom(xFraction: 0.31),
    ]

    static let bushes: [Bush] = [
        Bush(xFraction: 0.15, width: 13, height: 5, flowers: true),
        Bush(xFraction: 0.56, width: 10, height: 4, flowers: false),
        Bush(xFraction: 0.95, width: 8, height: 3, flowers: true),
    ]

    static let tallGrass: [TallGrass] = [
        TallGrass(xFraction: 0.07, blades: 4, height: 5, phase: 0.3),
        TallGrass(xFraction: 0.21, blades: 5, height: 4, phase: 1.2),
        TallGrass(xFraction: 0.33, blades: 4, height: 6, phase: 2.1),
        TallGrass(xFraction: 0.46, blades: 5, height: 4, phase: 3.4),
        TallGrass(xFraction: 0.58, blades: 4, height: 5, phase: 4.6),
        TallGrass(xFraction: 0.71, blades: 5, height: 6, phase: 5.2),
        TallGrass(xFraction: 0.88, blades: 4, height: 4, phase: 0.9),
    ]

    static let flowerClusters: [FlowerCluster] = [
        FlowerCluster(xFraction: 0.17, count: 4, kind: .daisy, spread: 4, phase: 0.2),
        FlowerCluster(xFraction: 0.29, count: 3, kind: .rose, spread: 3, phase: 1.4),
        FlowerCluster(xFraction: 0.43, count: 4, kind: .buttercup, spread: 4, phase: 2.7),
        FlowerCluster(xFraction: 0.55, count: 3, kind: .lavender, spread: 3, phase: 4.1),
        FlowerCluster(xFraction: 0.69, count: 4, kind: .poppy, spread: 4, phase: 5.3),
    ]

    static let skyBirds: [SkyBird] = [
        SkyBird(phase: 0.0, y: 7),
        SkyBird(phase: 12.0, y: 9),
        SkyBird(phase: 24.0, y: 6),
    ]

    static let dandelionSeeds: [DandelionSeed] = {
        var rng = SplitMix64(seed: 0xDA0D_E1E0)
        return (0..<8).map { _ in
            DandelionSeed(
                xFraction: rng.double(in: 0.08...0.9),
                phase: rng.unitDouble(),
                speed: rng.double(in: 0.012...0.026),
                drift: rng.double(in: 0.7...1.6),
                sway: rng.double(in: 0.8...1.8)
            )
        }
    }()

    static let cottage = Cottage(xFraction: 0.60)
    static let fallenLog = FallenLog(xFraction: 0.93, width: 24)

    static let fallingPetals: [FallingPetal] = {
        var rng = SplitMix64(seed: 0xFA11_1E60)
        return (0..<36).map { _ in
            FallingPetal(
                offsetX: rng.double(in: -58...26),
                startY: rng.double(in: 3...13),
                phase: rng.unitDouble(),
                speed: rng.double(in: 0.05...0.09),
                drift: rng.double(in: 0.7...1.5),
                flutter: rng.double(in: 1.5...5),
                flutterSpeed: rng.double(in: 0.9...2.3),
                spinSpeed: rng.double(in: 1.5...3.5),
                tone: rng.int(in: 0...2),
                wide: rng.unitDouble() > 0.55
            )
        }
    }()

    static let fallenPetals: [GroundPetal] = {
        var rng = SplitMix64(seed: 0xFA11_6A0D)
        return (0..<30).map { _ in
            GroundPetal(
                dx: rng.int(in: -58...30),
                dy: rng.int(in: 0...4),
                tone: rng.int(in: 0...2),
                wide: rng.unitDouble() > 0.68
            )
        }
    }()

    static let cherryTree = CherryTree(xFraction: 0.82)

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
        Cloud(xFraction: 0.10, y: 6, speed: 2.2, scale: 1.0),
        Cloud(xFraction: 0.48, y: 9, speed: 1.5, scale: 0.85),
        Cloud(xFraction: 0.80, y: 5, speed: 2.8, scale: 1.15),
    ]

    static let pines: [Pine] = [
        Pine(xFraction: 0.64),
        Pine(xFraction: 0.72),
    ]
}
