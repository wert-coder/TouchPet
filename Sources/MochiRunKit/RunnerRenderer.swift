import Foundation
import TouchPetKit

/// Composes one 30 pixel frame of MochiRun. Pure function: the game supplies
/// every position, the caller supplies the hour and a clock for ambient
/// twinkle, and the renderer never reads the system time.
public enum RunnerRenderer {
    public static let barHeight = 30

    private static let ink = RGB(hex: 0x101820)
    private static let inkSoft = RGB(hex: 0x1B2733)
    private static let cream = RGB(hex: 0xF7EFE2)
    private static let gold = RGB(hex: 0xF2C14E)
    private static let goldLight = RGB(hex: 0xFFE9A8)
    private static let coral = RGB(hex: 0xE8695A)
    private static let blossom = RGB(hex: 0xE9A7BE)
    private static let blossomDark = RGB(hex: 0xC97C99)
    private static let blossomLight = RGB(hex: 0xF6C9D8)
    private static let trunk = RGB(hex: 0x5A3A28)
    private static let trunkLight = RGB(hex: 0x76503A)
    private static let rock = RGB(hex: 0xA3AFA6)
    private static let rockDark = RGB(hex: 0x65716A)
    private static let rockLight = RGB(hex: 0xD8E0D6)
    private static let stump = RGB(hex: 0xB26C38)
    private static let stumpLight = RGB(hex: 0xE09A52)
    private static let thorn = RGB(hex: 0x2F5239)
    private static let thornLight = RGB(hex: 0x86A84C)
    /// Warm rim light on the hazards. Unlike the body colours this is not
    /// dimmed at night, so a rock or stump never dissolves into the grass.
    private static let hazardRim = RGB(hex: 0xFFE4A6)
    private static let berry = RGB(hex: 0xE85C55)
    private static let fishBody = RGB(hex: 0x5CB7C9)
    private static let fishDark = RGB(hex: 0x2E7F92)
    private static let fishBelly = RGB(hex: 0xD8F2F3)
    private static let shieldRing = RGB(hex: 0x7EE8E0)

    public static func render(
        game: RunnerGame,
        width: Int = 620,
        hour: Double = 12,
        time: Double = 0,
        best: Int = 0,
        newBest: Bool = false
    ) -> Canvas {
        let width = max(200, width)
        var canvas = Canvas(width: width, height: barHeight)
        let palette = Palette.at(hour: hour)

        drawSky(&canvas, palette: palette)
        drawStars(&canvas, palette: palette, time: time, width: width)
        drawCelestial(&canvas, palette: palette, hour: hour, width: width)
        drawClouds(&canvas, palette: palette, scroll: game.scroll, time: time, width: width)
        drawHills(&canvas, palette: palette, scroll: game.scroll, width: width)
        drawBushes(&canvas, palette: palette, scroll: game.scroll, width: width)
        drawCherryTrees(&canvas, palette: palette, scroll: game.scroll, width: width)
        drawGround(&canvas, palette: palette, scroll: game.scroll, width: width)
        drawGroundDetail(&canvas, palette: palette, scroll: game.scroll, width: width)
        drawAmbient(&canvas, palette: palette, scroll: game.scroll, time: time, width: width)

        drawObstacleShadows(&canvas, game: game, palette: palette)
        // Fish are pickups, not hazards. Draw them behind the hazards so a
        // bright trail can never hide the silhouette the player must react to.
        drawFish(&canvas, game: game, palette: palette, time: time)
        drawObstacles(&canvas, game: game, palette: palette)
        drawCatShadow(&canvas, game: game, palette: palette)
        drawCat(&canvas, game: game, time: time)
        drawParticles(&canvas, game: game)

        drawHUD(&canvas, game: game, palette: palette, width: width)
        drawOverlay(
            &canvas,
            game: game,
            palette: palette,
            width: width,
            best: best,
            newBest: newBest,
            time: time
        )
        return canvas
    }

    // MARK: - Sky

    private static func drawSky(_ canvas: inout Canvas, palette: Palette) {
        for y in 0..<barHeight {
            let t = Double(y) / Double(barHeight - 1)
            let color: RGB
            if t < 0.55 {
                color = RGB.lerp(palette.skyTop, palette.skyMid, t / 0.55)
            } else {
                color = RGB.lerp(palette.skyMid, palette.skyHorizon, (t - 0.55) / 0.45)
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
        guard palette.nightness > 0.28 else { return }
        let stars: [(Double, Double, Double, Int)] = [
            (0.10, 0.10, 0.2, 1), (0.17, 0.24, 1.4, 1), (0.26, 0.08, 2.1, 1),
            (0.34, 0.18, 0.8, 1), (0.45, 0.07, 1.9, 1), (0.54, 0.22, 0.3, 1),
            (0.63, 0.11, 2.4, 1), (0.72, 0.19, 1.1, 1), (0.81, 0.06, 0.6, 1),
            (0.90, 0.16, 1.7, 1), (0.96, 0.09, 2.7, 1), (0.40, 0.30, 1.2, 1),
        ]
        let amount = min(1, (palette.nightness - 0.28) / 0.55)
        for star in stars {
            let twinkle = 0.55 + 0.45 * sin(time * 1.7 + star.2)
            let mixed = RGB.lerp(
                palette.skyMid,
                RGB(hex: 0xFFF2CF),
                min(1, twinkle * amount)
            )
            let x = Int(star.0 * Double(width))
            let y = star.1 < 0.16 ? Int(star.1 * 30) + 1 : Int(star.1 * 24)
            canvas.setPixel(x, y, color: mixed)
            if star.3 > 1 {
                canvas.setPixel(x + 1, y, color: mixed)
            }
        }
    }

    private static func drawCelestial(
        _ canvas: inout Canvas,
        palette: Palette,
        hour: Double,
        width: Int
    ) {
        let isNight = palette.nightness > 0.45
        let x = width / 3
        let y = 3
        let body = isNight ? RGB(hex: 0xF4E9CE) : RGB(hex: 0xFFE7A6)
        let edge = isNight ? RGB(hex: 0xD8C9A6) : RGB(hex: 0xF2C14E)
        canvas.fillEllipse(
            in: PixelRect(x: x, y: y, width: 7, height: 7),
            color: body
        )
        canvas.fillEllipse(
            in: PixelRect(x: x + 1, y: y + 1, width: 5, height: 5),
            color: RGB.lerp(body, palette.skyHorizon, isNight ? 0.08 : 0.2)
        )
        if isNight {
            canvas.setPixel(x + 2, y + 2, color: edge)
            canvas.setPixel(x + 4, y + 4, color: edge)
            canvas.setPixel(x + 3, y + 5, color: edge)
        } else {
            canvas.setPixel(x + 2, y + 2, color: RGB(hex: 0xFFF7D6))
            let ray = RGB.lerp(edge, palette.skyHorizon, 0.5)
            canvas.setPixel(x - 2, y + 3, color: ray)
            canvas.setPixel(x + 8, y + 3, color: ray)
            canvas.setPixel(x + 3, y - 2, color: ray)
            canvas.setPixel(x + 3, y + 8, color: ray)
        }
    }

    private static func drawClouds(
        _ canvas: inout Canvas,
        palette: Palette,
        scroll: Double,
        time: Double,
        width: Int
    ) {
        let bases: [(Double, Int, Double)] = [
            (0.08, 4, 1.0),
            (0.42, 7, 0.8),
            (0.74, 3, 0.9),
        ]
        for (index, cloud) in bases.enumerated() {
            let period = Double(width) + 120
            let x = wrap(
                cloud.0 * period - scroll * 0.055 + time * 1.4 + Double(index) * 37,
                period
            ) - 40
            let y = cloud.1
            let widthScale = cloud.2
            let color = RGB.lerp(palette.cloud, palette.skyHorizon, 0.12)
            let cloudWidth = Int(18 * widthScale)
            canvas.fillEllipse(
                in: PixelRect(x: Int(x), y: y + 2, width: cloudWidth, height: 3),
                color: color
            )
            canvas.fillEllipse(
                in: PixelRect(x: Int(x) + 4, y: y, width: cloudWidth / 2, height: 4),
                color: color
            )
            canvas.fillEllipse(
                in: PixelRect(x: Int(x) + cloudWidth / 2, y: y + 1, width: cloudWidth / 2, height: 3),
                color: color
            )
        }
    }

    private static func drawHills(
        _ canvas: inout Canvas,
        palette: Palette,
        scroll: Double,
        width: Int
    ) {
        for x in 0..<width {
            let far = 18.0
                + sin((Double(x) + scroll * 0.14) / 72) * 2.2
                + sin((Double(x) + scroll * 0.09) / 31) * 0.8
            let farTop = max(12, min(23, Int(far.rounded())))
            canvas.fill(
                PixelRect(x: x, y: farTop, width: 1, height: 24 - farTop),
                color: palette.hillFar
            )
        }

        for x in 0..<width {
            let near = 21.0
                + sin((Double(x) + scroll * 0.28) / 54) * 1.6
                + sin((Double(x) + scroll * 0.18) / 23) * 0.6
            let nearTop = max(17, min(23, Int(near.rounded())))
            canvas.fill(
                PixelRect(x: x, y: nearTop, width: 1, height: 24 - nearTop),
                color: palette.hillNear
            )
        }
    }

    private static func drawCherryTrees(
        _ canvas: inout Canvas,
        palette: Palette,
        scroll: Double,
        width: Int
    ) {
        let bases: [Double] = [0.10, 0.46, 0.82]
        let canopy = RGB.lerp(blossom, palette.skyHorizon, 0.18 + palette.nightness * 0.28)
        let canopyDark = RGB.lerp(blossomDark, palette.skyTop, 0.22 + palette.nightness * 0.3)
        let canopyLight = RGB.lerp(blossomLight, palette.skyHorizon, 0.1)

        for (index, base) in bases.enumerated() {
            let period = Double(width) + 170
            let x = wrap(
                base * period - scroll * 0.22 + Double(index) * 19,
                period
            ) - 54
            let baseY = 24
            let treeHeight = 9 + (index % 2)
            let trunk = RGB.lerp(
                self.trunk,
                palette.hillNear,
                0.18 + palette.nightness * 0.24
            )
            let trunkLight = RGB.lerp(
                self.trunkLight,
                palette.hillNear,
                0.2 + palette.nightness * 0.24
            )
            let trunkX = Int(x) + 6
            canvas.fill(
                PixelRect(x: trunkX, y: baseY - treeHeight, width: 2, height: treeHeight),
                color: trunk
            )
            canvas.setPixel(trunkX + 1, baseY - treeHeight, color: trunkLight)
            canvas.setPixel(trunkX + 1, baseY - treeHeight + 3, color: trunkLight)

            // The trunk meets the grass with a small root flare.
            canvas.setPixel(trunkX - 1, baseY - 1, color: trunk)
            canvas.setPixel(trunkX + 2, baseY - 1, color: trunk)

            let canopyX = Int(x)
            let canopyY = baseY - treeHeight - 3
            canvas.fillEllipse(
                in: PixelRect(x: canopyX + 1, y: canopyY, width: 12, height: 7),
                color: canopyDark
            )
            canvas.fillEllipse(
                in: PixelRect(x: canopyX + 2, y: canopyY + 1, width: 10, height: 5),
                color: canopy
            )
            canvas.setPixel(canopyX + 4, canopyY + 1, color: canopyLight)
            canvas.setPixel(canopyX + 8, canopyY + 2, color: canopyLight)
            canvas.setPixel(canopyX + 6, canopyY + 5, color: canopyDark)
        }
    }

    private static func drawBushes(
        _ canvas: inout Canvas,
        palette: Palette,
        scroll: Double,
        width: Int
    ) {
        // Low, soft shrubs between the hills and the blossom trees. They are
        // deliberately round and darker than the meadow so the trunks read.
        let color = RGB.lerp(palette.hillNear, palette.ground, 0.2)
        let light = RGB.lerp(color, palette.grass, 0.28)
        for index in 0..<5 {
            let period = Double(width) + 130
            let x = Int(
                wrap(Double(index) * 149 - scroll * 0.3, period) - 35
            )
            let y = 21 + (index % 2)
            canvas.fillEllipse(
                in: PixelRect(x: x, y: y, width: 9, height: 4),
                color: color
            )
            canvas.fillEllipse(
                in: PixelRect(x: x + 2, y: y - 1, width: 5, height: 3),
                color: light
            )
        }
    }

    // MARK: - Ground

    private static func drawGround(
        _ canvas: inout Canvas,
        palette: Palette,
        scroll: Double,
        width: Int
    ) {
        canvas.fill(
            PixelRect(x: 0, y: 24, width: width, height: 6),
            color: palette.ground
        )
        canvas.fill(
            PixelRect(x: 0, y: 24, width: width, height: 1),
            color: palette.groundEdge
        )
        canvas.fill(
            PixelRect(x: 0, y: 25, width: width, height: 1),
            color: RGB.lerp(palette.groundEdge, palette.ground, 0.55)
        )
        canvas.fill(
            PixelRect(x: 0, y: 29, width: width, height: 1),
            color: RGB.lerp(palette.ground, palette.skyTop, 0.25)
        )

        let dash = RGB.lerp(palette.groundEdge, palette.grass, 0.45)
        let offset = Int(scroll.rounded()) % 29
        for index in -2..<Int(width / 29) + 3 {
            let x = index * 29 - offset
            canvas.fill(
                PixelRect(x: x, y: 27, width: 4, height: 1),
                color: dash
            )
        }
    }

    private static func drawGroundDetail(
        _ canvas: inout Canvas,
        palette: Palette,
        scroll: Double,
        width: Int
    ) {
        let blade = RGB.lerp(palette.grass, palette.groundEdge, 0.2)
        let offset = Int(scroll.rounded()) % 23
        for index in -2..<Int(width / 23) + 3 {
            let x = index * 23 - offset
            let height = (index & 3) == 0 ? 3 : 2
            canvas.fill(
                PixelRect(x: x, y: 24 - height, width: 1, height: height),
                color: blade
            )
            if index % 3 == 0 {
                canvas.setPixel(x + 2, 23, color: blade)
            }
        }

        let flowers: [RGB] = [
            RGB(hex: 0xF3A9B8),
            RGB(hex: 0xF6E3A0),
            RGB(hex: 0xE8EDF2),
        ]
        // Sparse little blooms. They sit on the grass edge rather than
        // speckling the whole bar.
        let flowerOffset = Int(scroll.rounded()) % 67
        for index in -1..<Int(width / 67) + 2 {
            let x = index * 67 - flowerOffset + 14
            let color = flowers[abs(index) % flowers.count]
            canvas.setPixel(x, 23, color: color)
            canvas.setPixel(x, 22, color: color)
        }

        let pebble = RGB.lerp(palette.groundEdge, palette.ground, 0.55)
        let pebbleOffset = Int(scroll.rounded()) % 34
        for index in -1..<Int(width / 34) + 2 {
            let x = index * 34 - pebbleOffset + 17
            canvas.setPixel(x, 27, color: pebble)
            canvas.setPixel(x + 1, 27, color: pebble)
        }
    }

    private static func drawAmbient(
        _ canvas: inout Canvas,
        palette: Palette,
        scroll: Double,
        time: Double,
        width: Int
    ) {
        // Petals ride a slower parallax than the ground.
        for index in 0..<4 {
            let period = Double(width) + 40
            let x = wrap(
                Double(index) * 157 - scroll * 0.32 + time * (8 + Double(index)),
                period
            ) - 20
            let y = 7 + index * 4 + Int((sin(time * 1.3 + Double(index)) * 2).rounded())
            let color = RGB.lerp(blossomLight, palette.skyHorizon, 0.25)
            canvas.blendPixel(Int(x), y, color: color, amount: 0.8)
        }

        guard palette.nightness > 0.45 else { return }
        for index in 0..<3 {
            let x = Int(
                wrap(Double(index) * 211 + time * (5 + Double(index)), Double(width))
            )
            let y = 18 + index * 2 + Int((sin(time * 1.1 + Double(index)) * 2).rounded())
            let glow = Int((sin(time * 2.4 + Double(index) * 1.8) * 0.5 + 0.5) * 3)
            if glow > 0 {
                canvas.setPixel(x, y, color: RGB(hex: 0xFFE9A8))
            }
            if glow > 2 {
                canvas.setPixel(x + 1, y, color: RGB(hex: 0xF2C14E))
            }
        }
    }

    // MARK: - Obstacles

    private static func drawObstacleShadows(
        _ canvas: inout Canvas,
        game: RunnerGame,
        palette: Palette
    ) {
        let shadow = RGB.lerp(palette.ground, RGB.black, 0.32)
        for obstacle in game.obstacles where !obstacle.broken {
            let x = Int(game.screenX(of: obstacle).rounded())
            guard x > -20, x < canvas.width + 20 else { continue }
            let width = obstacle.kind.isAerial
                ? obstacle.size.width / 2
                : obstacle.size.width + 3
            canvas.fillEllipse(
                in: PixelRect(x: x - 1, y: 23, width: width, height: 2),
                color: shadow
            )
        }
    }

    private static func drawObstacles(
        _ canvas: inout Canvas,
        game: RunnerGame,
        palette: Palette
    ) {
        for obstacle in game.obstacles where !obstacle.broken {
            let x = Int(game.screenX(of: obstacle).rounded())
            guard x > -30, x < canvas.width + 30 else { continue }
            let dim = palette.nightness * 0.18
            switch obstacle.kind {
            case .rock:
                drawRock(&canvas, x: x, dim: dim, palette: palette)
            case .stump:
                drawStump(&canvas, x: x, dim: dim, palette: palette)
            case .thorn:
                drawThorn(&canvas, x: x, dim: dim, palette: palette)
            case .branch:
                drawBranch(&canvas, x: x, dim: dim, palette: palette)
            }
        }
    }

    private static func drawRock(
        _ canvas: inout Canvas,
        x: Int,
        dim: Double,
        palette: Palette
    ) {
        let edge = RGB.lerp(ink, palette.skyTop, dim * 0.2)
        let dark = RGB.lerp(rockDark, palette.skyTop, dim)
        let body = RGB.lerp(rock, palette.skyTop, dim)
        let light = RGB.lerp(rockLight, palette.skyHorizon, dim * 0.5)
        let moss = RGB.lerp(thornLight, palette.skyTop, dim * 0.6)
        let rim = RGB.lerp(hazardRim, palette.skyHorizon, dim * 0.25)

        // A broad boulder with a chipped shoulder. A gold rim above the dark
        // outline separates it from the grass at day and night; the hitbox is
        // one row shorter than the drawn crest.
        canvas.fill(PixelRect(x: x + 2, y: 16, width: 6, height: 1), color: rim)
        canvas.setPixel(x + 1, 17, color: rim)
        canvas.setPixel(x + 8, 17, color: rim)
        canvas.setPixel(x, 18, color: rim)
        canvas.setPixel(x + 10, 18, color: rim)
        canvas.setPixel(x - 1, 20, color: rim)
        canvas.fill(PixelRect(x: x + 2, y: 17, width: 6, height: 1), color: edge)
        canvas.fill(PixelRect(x: x + 1, y: 18, width: 9, height: 1), color: edge)
        canvas.fill(PixelRect(x: x, y: 19, width: 11, height: 2), color: edge)
        canvas.fill(PixelRect(x: x - 1, y: 21, width: 12, height: 4), color: edge)

        canvas.fill(PixelRect(x: x + 2, y: 18, width: 7, height: 1), color: body)
        canvas.fill(PixelRect(x: x + 1, y: 19, width: 9, height: 2), color: body)
        canvas.fill(PixelRect(x: x, y: 21, width: 10, height: 3), color: body)
        canvas.fill(PixelRect(x: x, y: 24, width: 10, height: 1), color: dark)

        canvas.fill(PixelRect(x: x + 3, y: 18, width: 4, height: 1), color: light)
        canvas.fill(PixelRect(x: x + 2, y: 19, width: 2, height: 1), color: light)
        canvas.setPixel(x + 8, 19, color: dark)
        canvas.setPixel(x + 9, 20, color: dark)
        canvas.setPixel(x + 9, 21, color: dark)
        canvas.setPixel(x + 4, 21, color: dark)
        canvas.setPixel(x + 4, 22, color: dark)
        canvas.setPixel(x + 5, 23, color: dark)
        canvas.setPixel(x + 1, 21, color: moss)
        canvas.setPixel(x + 2, 20, color: moss)
        canvas.setPixel(x + 3, 20, color: moss)
        canvas.setPixel(x + 2, 23, color: RGB.lerp(body, dark, 0.35))
    }

    private static func drawStump(
        _ canvas: inout Canvas,
        x: Int,
        dim: Double,
        palette: Palette
    ) {
        let edge = RGB.lerp(ink, palette.skyTop, dim * 0.2)
        let dark = RGB.lerp(trunk, palette.skyTop, dim)
        let body = RGB.lerp(stump, palette.skyTop, dim)
        let light = RGB.lerp(stumpLight, palette.skyHorizon, dim * 0.4)
        let ring = RGB.lerp(cream, palette.skyHorizon, dim * 0.45)
        let rim = RGB.lerp(hazardRim, palette.skyHorizon, dim * 0.25)

        // A tall cut stump. The gold cap and pale cut surface separate it from
        // the grass even at 1x, and stay legible at night.
        canvas.fill(PixelRect(x: x + 1, y: 15, width: 8, height: 1), color: rim)
        canvas.setPixel(x, 16, color: rim)
        canvas.setPixel(x + 9, 16, color: rim)
        canvas.setPixel(x - 1, 17, color: rim)
        canvas.fill(PixelRect(x: x + 1, y: 16, width: 8, height: 1), color: edge)
        canvas.fill(PixelRect(x: x, y: 17, width: 10, height: 7), color: edge)
        canvas.fill(PixelRect(x: x - 1, y: 24, width: 12, height: 1), color: edge)

        canvas.fill(PixelRect(x: x + 2, y: 16, width: 6, height: 1), color: light)
        canvas.fill(PixelRect(x: x + 1, y: 17, width: 8, height: 1), color: light)
        canvas.fill(PixelRect(x: x + 1, y: 18, width: 8, height: 6), color: body)
        canvas.fill(PixelRect(x: x, y: 24, width: 10, height: 1), color: body)

        canvas.setPixel(x + 3, 17, color: ring)
        canvas.setPixel(x + 4, 17, color: ring)
        canvas.setPixel(x + 3, 18, color: dark)
        canvas.setPixel(x + 4, 18, color: RGB.lerp(body, dark, 0.5))
        canvas.fill(PixelRect(x: x, y: 18, width: 1, height: 6), color: dark)
        canvas.fill(PixelRect(x: x + 9, y: 18, width: 1, height: 6), color: dark)
        canvas.setPixel(x + 3, 20, color: dark)
        canvas.setPixel(x + 5, 21, color: dark)
        canvas.setPixel(x + 6, 22, color: dark)
        canvas.setPixel(x + 2, 23, color: RGB.lerp(body, dark, 0.35))
        canvas.setPixel(x - 1, 24, color: body)
        canvas.setPixel(x + 10, 24, color: body)
        canvas.setPixel(x + 2, 24, color: light)
    }

    private static func drawThorn(
        _ canvas: inout Canvas,
        x: Int,
        dim: Double,
        palette: Palette
    ) {
        let edge = RGB.lerp(ink, palette.skyTop, dim * 0.15)
        let dark = RGB.lerp(thorn, palette.skyTop, dim)
        let body = RGB.lerp(thornLight, palette.skyTop, dim)
        let tip = RGB.lerp(cream, palette.skyHorizon, dim * 0.4)
        let rim = RGB.lerp(hazardRim, palette.skyHorizon, dim * 0.25)

        // A dense bramble mass rather than three thin canes. A gold rim over
        // the dark outline, pale thorns, and bright berries make it visible at
        // actual size instead of a green smudge on the grass.
        canvas.fill(PixelRect(x: x + 4, y: 15, width: 3, height: 1), color: rim)
        canvas.setPixel(x + 3, 16, color: rim)
        canvas.setPixel(x + 7, 16, color: rim)
        canvas.setPixel(x + 1, 17, color: rim)
        canvas.setPixel(x + 9, 17, color: rim)
        canvas.setPixel(x, 18, color: rim)
        canvas.setPixel(x + 10, 18, color: rim)
        canvas.fill(PixelRect(x: x + 4, y: 16, width: 3, height: 1), color: edge)
        canvas.fill(PixelRect(x: x + 2, y: 17, width: 7, height: 1), color: edge)
        canvas.fill(PixelRect(x: x + 1, y: 18, width: 9, height: 1), color: edge)
        canvas.fill(PixelRect(x: x - 1, y: 19, width: 12, height: 3), color: edge)
        canvas.fill(PixelRect(x: x, y: 22, width: 10, height: 2), color: edge)
        canvas.fill(PixelRect(x: x - 1, y: 24, width: 12, height: 1), color: edge)

        canvas.fill(PixelRect(x: x + 3, y: 17, width: 5, height: 1), color: dark)
        canvas.fill(PixelRect(x: x + 2, y: 18, width: 7, height: 1), color: dark)
        canvas.fill(PixelRect(x: x, y: 19, width: 10, height: 2), color: dark)
        canvas.fill(PixelRect(x: x + 1, y: 21, width: 9, height: 1), color: dark)
        canvas.fill(PixelRect(x: x + 1, y: 22, width: 8, height: 2), color: dark)

        // Upright canes and side shoots catch the light.
        canvas.fill(PixelRect(x: x + 3, y: 18, width: 1, height: 4), color: body)
        canvas.fill(PixelRect(x: x + 6, y: 17, width: 1, height: 5), color: body)
        canvas.fill(PixelRect(x: x + 8, y: 19, width: 1, height: 4), color: body)
        canvas.fill(PixelRect(x: x + 1, y: 20, width: 3, height: 1), color: body)
        canvas.fill(PixelRect(x: x + 5, y: 20, width: 4, height: 1), color: body)
        canvas.fill(PixelRect(x: x + 2, y: 23, width: 6, height: 1), color: body)

        // Pale thorn tips and berries break up the green mass.
        canvas.setPixel(x + 4, 16, color: tip)
        canvas.setPixel(x + 1, 18, color: tip)
        canvas.setPixel(x + 9, 18, color: tip)
        canvas.setPixel(x - 1, 20, color: tip)
        canvas.setPixel(x + 10, 21, color: tip)
        canvas.setPixel(x + 2, 21, color: tip)

        // Two fat berry clusters read as colour at 1x; single pixels did not.
        canvas.fill(PixelRect(x: x + 6, y: 19, width: 2, height: 2), color: berry)
        canvas.setPixel(x + 6, 19, color: RGB.lerp(berry, cream, 0.45))
        canvas.fill(PixelRect(x: x + 2, y: 22, width: 2, height: 2), color: berry)
        canvas.setPixel(x + 2, 22, color: RGB.lerp(berry, cream, 0.45))
        canvas.setPixel(x + 8, 23, color: berry)
    }

    private static func drawBranch(
        _ canvas: inout Canvas,
        x: Int,
        dim: Double,
        palette: Palette
    ) {
        let edge = RGB.lerp(ink, palette.skyTop, dim * 0.2)
        let dark = RGB.lerp(trunk, palette.skyTop, dim)
        let body = RGB.lerp(trunkLight, palette.skyTop, dim)
        let leaf = RGB.lerp(thornLight, palette.skyTop, dim * 0.4)
        let leafDark = RGB.lerp(thorn, palette.skyTop, dim * 0.4)
        let flower = RGB.lerp(blossom, palette.skyHorizon, dim * 0.5)
        let rim = RGB.lerp(hazardRim, palette.skyHorizon, dim * 0.25)

        // The trunk continues off the top of the bar, so the low limb reads as
        // part of a real tree instead of a floating limbo stick.
        let trunkX = x + 12
        canvas.fill(PixelRect(x: trunkX, y: 0, width: 4, height: 15), color: edge)
        canvas.fill(PixelRect(x: trunkX + 1, y: 0, width: 2, height: 15), color: dark)
        canvas.fill(PixelRect(x: trunkX + 2, y: 0, width: 1, height: 15), color: body)

        // A short upper twig hints at the canopy above the bar.
        canvas.fill(PixelRect(x: x + 8, y: 3, width: 6, height: 1), color: dark)
        canvas.setPixel(x + 7, 2, color: leaf)
        canvas.setPixel(x + 8, 2, color: leafDark)
        canvas.setPixel(x + 10, 2, color: leaf)
        canvas.setPixel(x + 12, 1, color: leaf)

        // A thick, low limb: the mass is the warning that this one must be
        // slid under, not jumped. Its top row starts high enough that the
        // cat's entire jump arc still overlaps the limb.
        canvas.fill(PixelRect(x: x + 4, y: 11, width: 12, height: 1), color: edge)
        canvas.fill(PixelRect(x: x + 1, y: 12, width: 15, height: 1), color: edge)
        canvas.fill(PixelRect(x: x, y: 13, width: 17, height: 1), color: edge)
        canvas.fill(PixelRect(x: x + 1, y: 14, width: 15, height: 1), color: dark)
        canvas.fill(PixelRect(x: x + 2, y: 15, width: 13, height: 1), color: leafDark)

        canvas.fill(PixelRect(x: x + 4, y: 12, width: 12, height: 1), color: dark)
        canvas.fill(PixelRect(x: x + 1, y: 13, width: 16, height: 1), color: body)
        canvas.fill(PixelRect(x: x + 2, y: 14, width: 12, height: 1), color: dark)

        canvas.setPixel(x + 3, 12, color: body)
        canvas.setPixel(x + 6, 11, color: leaf)
        canvas.setPixel(x + 9, 12, color: leaf)
        canvas.setPixel(x + 13, 12, color: leaf)
        canvas.setPixel(x + 4, 14, color: leaf)
        canvas.setPixel(x + 7, 15, color: leafDark)
        canvas.setPixel(x + 10, 14, color: leaf)
        canvas.setPixel(x + 14, 15, color: leaf)
        canvas.setPixel(x + 2, 13, color: flower)
        canvas.setPixel(x + 6, 13, color: flower)
        canvas.setPixel(x + 9, 14, color: flower)
        canvas.setPixel(x + 13, 13, color: flower)
        canvas.setPixel(x + 5, 15, color: flower)

        // Gold dashes along the underside mark the line the cat must slide
        // under, and a lit leading tip pulls the eye to the incoming limb.
        for dash in stride(from: x + 3, through: x + 13, by: 3) {
            canvas.setPixel(dash, 15, color: rim)
        }
        canvas.setPixel(x, 13, color: rim)
        canvas.setPixel(x + 1, 12, color: rim)
    }

    // MARK: - Fish

    private static func drawFish(
        _ canvas: inout Canvas,
        game: RunnerGame,
        palette: Palette,
        time: Double
    ) {
        for fish in game.fish {
            let x = Int(game.screenX(of: fish).rounded())
            guard x > -20, x < canvas.width + 20 else { continue }
            let bob = Int((sin(time * 5 + Double(fish.id) * 1.7) * 0.9).rounded())
            let y = fish.y + bob
            let body = fish.golden ? gold : fishBody
            let dark = fish.golden ? RGB(hex: 0xC58E26) : fishDark
            let belly = fish.golden ? goldLight : fishBelly

            // Shadow keeps a bright fish readable over a bright sky.
            canvas.fillEllipse(
                in: PixelRect(x: x, y: y + 1, width: 4, height: 2),
                color: RGB.lerp(dark, palette.skyHorizon, 0.15)
            )
            canvas.fill(PixelRect(x: x + 1, y: y, width: 3, height: 2), color: body)
            canvas.setPixel(x + 1, y + 1, color: belly)
            canvas.setPixel(x, y, color: dark)
            canvas.setPixel(x + 4, y, color: dark)
            canvas.setPixel(x + 4, y + 1, color: body)
            canvas.setPixel(x + 2, y, color: cream)
            canvas.setPixel(x + 3, y, color: dark)
            if fish.golden {
                let twinkle = Int(time * 6 + Double(fish.id)) % 3
                if twinkle == 0 {
                    canvas.setPixel(x + 2, y - 1, color: goldLight)
                }
            }
        }
    }

    // MARK: - Cat

    private static func drawCatShadow(
        _ canvas: inout Canvas,
        game: RunnerGame,
        palette: Palette
    ) {
        let height = game.player.y
        let shrink = min(6, Int(height / 2))
        let width = max(4, 12 - shrink)
        let shadow = RGB.lerp(palette.ground, RGB.black, 0.3)
        canvas.fillEllipse(
            in: PixelRect(
                x: Int(game.catX.rounded()) - width / 2,
                y: 23,
                width: width,
                height: 2
            ),
            color: shadow
        )
    }

    private static func drawCat(
        _ canvas: inout Canvas,
        game: RunnerGame,
        time: Double
    ) {
        if game.phase == .dead {
            let sprite = MochiRunnerSprite.render(.dead)
            canvas.blit(sprite, x: Int(game.catX.rounded()) - 9, y: 12)
            return
        }

        if game.player.invulnerable > 0, Int(time * 24) % 2 == 0 {
            return
        }

        let pose: MochiRunnerPose
        if game.player.sliding {
            pose = .slide
        } else if !game.player.grounded {
            pose = game.player.velocity > 8 ? .jump : .fall
        } else {
            pose = .run
        }

        let sprite = MochiRunnerSprite.render(
            pose,
            phase: game.player.runPhase,
            squash: game.player.squash
        )
        let y = RunnerTuning.groundY - MochiRunnerSprite.height - Int(game.player.y.rounded())
        canvas.blit(sprite, x: Int(game.catX.rounded()) - 9, y: y)

        if game.player.shield > 0 {
            drawShield(&canvas, game: game, time: time)
        }
    }

    private static func drawShield(
        _ canvas: inout Canvas,
        game: RunnerGame,
        time: Double
    ) {
        let cx = game.catX + 2
        let cy = Double(RunnerTuning.groundY) - game.player.y - 6.5
        let radiusX = 11.5
        let radiusY = 6.5
        let pulse = game.player.shield < 1.2 && Int(time * 12) % 2 == 0
        guard !pulse else { return }
        let steps = 34
        for step in 0..<steps {
            guard step % 2 == 0 else { continue }
            let angle = Double(step) / Double(steps) * 2 * .pi
            let x = Int((cx + cos(angle) * radiusX).rounded())
            let y = Int((cy + sin(angle) * radiusY).rounded())
            guard y < RunnerTuning.groundY else { continue }
            let color: RGB
            if step % 6 == 0 {
                color = goldLight
            } else if step % 4 == 0 {
                color = shieldRing
            } else {
                color = RGB.lerp(shieldRing, fishDark, 0.45)
            }
            canvas.setPixel(x, y, color: color)
        }
    }

    private static func drawParticles(_ canvas: inout Canvas, game: RunnerGame) {
        for particle in game.particles {
            let amount = max(0, min(1, particle.life / particle.maxLife))
            let color: RGB
            switch particle.kind {
            case .dust: color = RGB(hex: 0xD8C9A6)
            case .sparkle: color = goldLight
            case .crash: color = RGB.lerp(coral, cream, amount * 0.4)
            case .shield: color = RGB.lerp(shieldRing, goldLight, 0.3)
            }
            let x = Int(particle.x.rounded())
            let y = Int(particle.y.rounded())
            if particle.size <= 1 {
                canvas.blendPixel(x, y, color: color, amount: amount)
            } else {
                canvas.blend(
                    PixelRect(x: x, y: y, width: 2, height: 2),
                    color: color,
                    amount: amount
                )
            }
        }
    }

    // MARK: - HUD and overlays

    private static func drawHUD(
        _ canvas: inout Canvas,
        game: RunnerGame,
        palette: Palette,
        width: Int
    ) {
        let sky = RGB.lerp(palette.skyTop, palette.skyHorizon, 0.35)
        let lightText = sky.luminance < 0.58
        let color = lightText ? cream : ink
        let shadow = lightText ? ink : cream

        let score = String(format: "%05d", min(99999, game.score))
        let scoreWidth = PixelFont.width(of: score, scale: 1)
        let scoreX = width - scoreWidth - 5
        drawPixelText(
            score,
            into: &canvas,
            x: scoreX,
            y: 2,
            scale: 1,
            color: color,
            shadow: shadow
        )

        let fishText = "\(game.fishCollected)"
        let fishWidth = PixelFont.width(of: fishText, scale: 1)
        drawMiniFish(&canvas, x: width - fishWidth - 12, y: 8)
        drawPixelText(
            fishText,
            into: &canvas,
            x: width - fishWidth - 5,
            y: 8,
            scale: 1,
            color: color,
            shadow: shadow
        )

        if game.player.shield > 0 {
            let seconds = Int(ceil(game.player.shield))
            let shieldText = "\(seconds)s"
            let shieldWidth = PixelFont.width(of: shieldText, scale: 1)
            drawPixelText(
                shieldText,
                into: &canvas,
                x: width - shieldWidth - 5,
                y: 15,
                scale: 1,
                color: goldLight,
                shadow: ink
            )
        }
    }

    private static func drawMiniFish(_ canvas: inout Canvas, x: Int, y: Int) {
        canvas.fill(PixelRect(x: x + 1, y: y, width: 3, height: 2), color: fishBody)
        canvas.setPixel(x, y, color: fishDark)
        canvas.setPixel(x + 4, y, color: fishDark)
        canvas.setPixel(x + 4, y + 1, color: fishBody)
        canvas.setPixel(x + 2, y, color: cream)
        canvas.setPixel(x + 3, y, color: fishDark)
    }

    private static func drawOverlay(
        _ canvas: inout Canvas,
        game: RunnerGame,
        palette: Palette,
        width: Int,
        best: Int,
        newBest: Bool,
        time: Double
    ) {
        switch game.phase {
        case .ready:
            drawReadyPanel(&canvas, width: width, best: best, time: time)
        case .dead:
            guard game.deathElapsed > 0.12 else { return }
            drawGameOverPanel(
                &canvas,
                width: width,
                score: game.score,
                best: best,
                newBest: newBest,
                time: time
            )
        case .running:
            break
        }
    }

    private static func drawReadyPanel(
        _ canvas: inout Canvas,
        width: Int,
        best: Int,
        time: Double
    ) {
        let panelWidth = min(176, width - 12)
        let panelHeight = 26
        let x = (width - panelWidth) / 2
        let y = 2
        canvas.fillRounded(
            PixelRect(x: x, y: y, width: panelWidth, height: panelHeight),
            radius: 4,
            color: ink
        )
        canvas.fill(
            PixelRect(x: x + 1, y: y, width: panelWidth - 2, height: 1),
            color: RGB(hex: 0x2D4050)
        )

        let titleScale = 2
        let mochi = "mochi"
        let run = "run"
        let space = PixelFont.width(of: " ", scale: titleScale)
        let titleWidth = PixelFont.width(of: mochi, scale: titleScale)
            + space
            + PixelFont.width(of: run, scale: titleScale)
        let titleX = x + (panelWidth - titleWidth) / 2
        PixelFont.draw(
            mochi,
            into: &canvas,
            x: titleX,
            y: y + 4,
            scale: titleScale,
            color: cream
        )
        PixelFont.draw(
            run,
            into: &canvas,
            x: titleX + PixelFont.width(of: mochi, scale: titleScale) + space,
            y: y + 4,
            scale: titleScale,
            color: gold
        )

        let prompt = "tap to run"
        let promptWidth = PixelFont.width(of: prompt, scale: 1)
        let blink = Int(time * 2) % 2 == 0
        PixelFont.draw(
            prompt,
            into: &canvas,
            x: x + (panelWidth - promptWidth) / 2,
            y: y + 15,
            scale: 1,
            color: blink ? cream : RGB(hex: 0x9AA7B2)
        )

        let bestText = String(format: "best %05d", min(99999, best))
        let bestWidth = PixelFont.width(of: bestText, scale: 1)
        PixelFont.draw(
            bestText,
            into: &canvas,
            x: x + (panelWidth - bestWidth) / 2,
            y: y + 21,
            scale: 1,
            color: best > 0 ? gold : RGB(hex: 0x9AA7B2)
        )
    }

    private static func drawGameOverPanel(
        _ canvas: inout Canvas,
        width: Int,
        score: Int,
        best: Int,
        newBest: Bool,
        time: Double
    ) {
        let panelWidth = min(190, width - 12)
        let panelHeight = 27
        let x = (width - panelWidth) / 2
        let y = 1
        canvas.fillRounded(
            PixelRect(x: x, y: y, width: panelWidth, height: panelHeight),
            radius: 4,
            color: ink
        )
        canvas.fill(
            PixelRect(x: x + 1, y: y, width: panelWidth - 2, height: 1),
            color: RGB(hex: 0x2D4050)
        )

        let isBest = newBest && score > 0
        let title = isBest ? "new best!" : "game over"
        let titleColor = isBest ? goldLight : coral
        let titleWidth = PixelFont.width(of: title, scale: 2)
        PixelFont.draw(
            title,
            into: &canvas,
            x: x + (panelWidth - titleWidth) / 2,
            y: y + 3,
            scale: 2,
            color: titleColor
        )

        let scoreText = String(format: "score %05d  best %05d", min(99999, score), min(99999, best))
        let scoreWidth = PixelFont.width(of: scoreText, scale: 1)
        PixelFont.draw(
            scoreText,
            into: &canvas,
            x: x + (panelWidth - scoreWidth) / 2,
            y: y + 15,
            scale: 1,
            color: cream
        )

        let retry = "tap to retry"
        let retryWidth = PixelFont.width(of: retry, scale: 1)
        let visible = floor(time * 2).truncatingRemainder(dividingBy: 2) == 0
        PixelFont.draw(
            retry,
            into: &canvas,
            x: x + (panelWidth - retryWidth) / 2,
            y: y + 21,
            scale: 1,
            color: visible ? gold : RGB(hex: 0x9AA7B2)
        )
    }

    private static func drawPixelText(
        _ text: String,
        into canvas: inout Canvas,
        x: Int,
        y: Int,
        scale: Int,
        color: RGB,
        shadow: RGB
    ) {
        PixelFont.draw(
            text,
            into: &canvas,
            x: x + 1,
            y: y + 1,
            scale: scale,
            color: shadow
        )
        PixelFont.draw(
            text,
            into: &canvas,
            x: x,
            y: y,
            scale: scale,
            color: color
        )
    }

    private static func wrap(_ value: Double, _ period: Double) -> Double {
        guard period > 0 else { return 0 }
        let remainder = value.truncatingRemainder(dividingBy: period)
        return remainder < 0 ? remainder + period : remainder
    }
}
