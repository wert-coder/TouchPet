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
        drawGround(&canvas, palette: palette, time: options.time, width: width)
        drawCherryTreeBase(&canvas, palette: palette, width: width)
        drawCherryTree(&canvas, palette: palette, time: options.time, width: width)
        drawFireflies(&canvas, palette: palette, time: options.time, width: width)

        drawShadow(&canvas, palette: palette, catX: state.catX)
        drawCat(&canvas, state: state)
        drawFallingPetals(&canvas, palette: palette, time: options.time, width: width)
        drawParticles(&canvas, particles: state.particles)

        if options.showEscapeKey {
            drawEscapeKey(&canvas, palette: palette, pressed: options.escapePressed)
        }

        return canvas
    }

    // MARK: - Sky

    /// A slow, layered breeze. Values stay in roughly `-1...1`; the different
    /// periods keep gusts from looking like a metronome.
    private static func wind(at time: Double) -> Double {
        sin(time * 0.37 + 0.4) * 0.5
            + sin(time * 0.71 + 2.1) * 0.3
            + sin(time * 0.17 + 1.3) * 0.2
    }

    private static func treeX(for width: Int) -> Int {
        Int((Double(width) * Environment.cherryTree.xFraction).rounded())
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

        let breeze = wind(at: time)
        for bush in Environment.bushes {
            drawBush(&canvas, x: Int(bush.xFraction * Double(width)), bush: bush, palette: palette)
        }
        for tuft in Environment.tufts {
            drawTuft(&canvas, x: Int(tuft.xFraction * Double(width)), tuft: tuft, breeze: breeze, time: time, palette: palette)
        }
        for flower in Environment.flowers {
            drawFlower(&canvas, x: Int(flower.xFraction * Double(width)), flower: flower, breeze: breeze, time: time, palette: palette)
        }
        for rock in Environment.rocks {
            drawRock(&canvas, x: Int(rock.xFraction * Double(width)), rock: rock, palette: palette)
        }
        for mushroom in Environment.mushrooms {
            drawMushroom(&canvas, x: Int(mushroom.xFraction * Double(width)), mushroom: mushroom, palette: palette)
        }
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

    // MARK: - Cherry tree

    private static func drawCherryTreeBase(
        _ canvas: inout Canvas,
        palette: Palette,
        width: Int
    ) {
        let x = treeX(for: width)
        let shadow = palette.ground.mixed(with: .black, amount: 0.26)
        canvas.fillEllipse(
            in: PixelRect(x: x - 18, y: groundTop, width: 36, height: 3),
            color: shadow
        )

        let tones = blossomTones(palette: palette)
        for petal in Environment.fallenPetals {
            let px = x + petal.dx
            let py = groundTop + petal.dy
            canvas.blendPixel(px, py, color: tones[petal.tone], amount: 0.85)
            if petal.wide {
                canvas.blendPixel(px + 1, py, color: tones[(petal.tone + 1) % tones.count], amount: 0.55)
            }
        }
    }

    private static func drawCherryTree(
        _ canvas: inout Canvas,
        palette: Palette,
        time: Double,
        width: Int
    ) {
        let x = treeX(for: width)
        let sway = Int((wind(at: time) * 1.6).rounded())
        let night = palette.nightness

        var tree = Canvas(width: 58, height: 26)
        let bark = RGB(hex: 0x6B4A3B).mixed(with: .black, amount: 0.10 + night * 0.45)
        let barkLight = RGB(hex: 0x8A6350).mixed(with: .black, amount: 0.08 + night * 0.45)
        let blossomShadow = RGB(hex: 0xD97C9B).mixed(with: palette.skyMid, amount: night * 0.50)
        let blossom = RGB(hex: 0xF2A0B8).mixed(with: palette.skyMid, amount: night * 0.50)
        let blossomLight = RGB(hex: 0xFFC9D8).mixed(with: palette.skyMid, amount: night * 0.48)
        let blossomHighlight = RGB(hex: 0xFFE6EE).mixed(with: palette.skyMid, amount: night * 0.45)
        let blossomDeep = RGB(hex: 0xB85C7D).mixed(with: palette.skyMid, amount: night * 0.45)

        // Trunk and roots.
        tree.fill(PixelRect(x: 28, y: 16, width: 4, height: 9), color: bark)
        tree.fill(PixelRect(x: 29, y: 14, width: 3, height: 3), color: bark)
        tree.fill(PixelRect(x: 29, y: 17, width: 1, height: 5), color: barkLight)
        tree.fill(PixelRect(x: 25, y: 23, width: 3, height: 1), color: bark)
        tree.fill(PixelRect(x: 32, y: 23, width: 3, height: 1), color: bark)
        tree.fill(PixelRect(x: 27, y: 24, width: 8, height: 1), color: bark)

        // Branches lean into the breeze and break the canopy silhouette.
        tree.drawLine(fromX: 29, fromY: 16, toX: 16 + sway, toY: 12, thickness: 2, color: bark)
        tree.drawLine(fromX: 30, fromY: 15, toX: 43 + sway, toY: 10, thickness: 2, color: bark)
        tree.drawLine(fromX: 29, fromY: 17, toX: 23 + sway, toY: 15, thickness: 1, color: bark)
        tree.drawLine(fromX: 30, fromY: 16, toX: 37 + sway, toY: 14, thickness: 1, color: bark)
        tree.drawLine(fromX: 28, fromY: 18, toX: 18 + sway, toY: 16, thickness: 1, color: bark)
        tree.drawLine(fromX: 30, fromY: 18, toX: 41 + sway, toY: 16, thickness: 1, color: bark)

        func cluster(_ x: Int, _ y: Int, _ width: Int, _ height: Int, _ color: RGB) {
            tree.fillEllipse(
                in: PixelRect(x: x + sway, y: y, width: width, height: height),
                color: color
            )
        }

        // Shadow underside, then the main mass, then sunlit crowns.
        cluster(13, 6, 15, 10, blossomShadow)
        cluster(27, 5, 16, 11, blossomShadow)
        cluster(19, 1, 17, 10, blossomShadow)
        cluster(16, 9, 13, 8, blossomShadow)
        cluster(25, 9, 13, 8, blossomShadow)

        cluster(14, 5, 13, 9, blossom)
        cluster(28, 4, 14, 10, blossom)
        cluster(20, 1, 15, 9, blossom)
        cluster(17, 8, 11, 7, blossom)
        cluster(26, 8, 11, 7, blossom)
        cluster(21, 5, 13, 8, blossom)

        cluster(17, 4, 8, 3, blossomLight)
        cluster(30, 4, 7, 3, blossomLight)
        cluster(22, 2, 8, 2, blossomLight)
        cluster(19, 9, 6, 2, blossomLight)
        cluster(28, 8, 6, 2, blossomLight)

        // Individual petals and shade pockets give the canopy texture.
        for point in [(21, 3), (26, 2), (31, 5), (18, 5), (36, 9), (24, 7), (16, 9), (33, 10)] {
            tree.setPixel(point.0, point.1, color: blossomHighlight)
        }
        for point in [(18, 12), (24, 11), (30, 12), (35, 10), (21, 8), (28, 9)] {
            tree.setPixel(point.0, point.1, color: blossomDeep)
        }
        tree.fill(PixelRect(x: 22, y: 13, width: 2, height: 1), color: blossomDeep)
        tree.fill(PixelRect(x: 32, y: 11, width: 2, height: 1), color: blossomDeep)

        tree.outline(color: RGB(hex: 0x5C3142).mixed(with: .black, amount: night * 0.30))
        canvas.blit(tree, x: x - 29, y: 0)
    }

    private static func blossomTones(palette: Palette) -> [RGB] {
        let night = palette.nightness * 0.55
        return [
            RGB(hex: 0xFFD9E4).mixed(with: palette.skyMid, amount: night),
            RGB(hex: 0xF3A4BD).mixed(with: palette.skyMid, amount: night),
            RGB(hex: 0xD97C9B).mixed(with: palette.skyMid, amount: night),
        ]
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
            guard progress < 0.94 else { continue }

            let startX = Double(x) + petal.offsetX + breeze * 1.2
            let startY = 4.0 + petal.startY
            let endY = Double(groundTop - 1)
            let y = startY + (endY - startY) * progress
            let flutter = sin(time * petal.flutterSpeed + petal.phase * 6.28) * petal.flutter
            let drift = breeze * progress * progress * 42
            let px = Int((startX + flutter + drift).rounded())
            let py = Int(y.rounded())
            let fade = min(1.0, progress * 10, (0.94 - progress) * 14)

            canvas.blendPixel(px, py, color: tones[petal.tone], amount: max(0.12, fade))
            if petal.wide {
                canvas.blendPixel(
                    px + 1,
                    py,
                    color: tones[(petal.tone + 1) % tones.count],
                    amount: max(0.10, fade * 0.7)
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
        let flutter: Double
        let flutterSpeed: Double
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

    static let fallingPetals: [FallingPetal] = {
        var rng = SplitMix64(seed: 0xFA11_1E60)
        return (0..<30).map { _ in
            FallingPetal(
                offsetX: rng.double(in: -17...17),
                startY: rng.double(in: 0...6),
                phase: rng.unitDouble(),
                speed: rng.double(in: 0.055...0.095),
                flutter: rng.double(in: 1.4...4.2),
                flutterSpeed: rng.double(in: 1.1...2.4),
                tone: rng.int(in: 0...2),
                wide: rng.unitDouble() > 0.62
            )
        }
    }()

    static let fallenPetals: [GroundPetal] = {
        var rng = SplitMix64(seed: 0xFA11_6A0D)
        return (0..<16).map { _ in
            GroundPetal(
                dx: rng.int(in: -18...20),
                dy: rng.int(in: 0...5),
                tone: rng.int(in: 0...2),
                wide: rng.unitDouble() > 0.7
            )
        }
    }()

    static let cherryTree = CherryTree(xFraction: 0.84)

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
