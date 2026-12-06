import Foundation

/// Seaside Dusk: a warm beach at the edge of a teal sea. The lighthouse beam,
/// pier, palms, and gulls carry the place; the sand stays open so the cat is
/// still the brightest, most readable thing on the bar.
enum SeasideDusk {
    private struct Gull {
        let startX: Double
        let y: Int
        let speed: Double
        let phase: Double
    }

    private static let gulls: [Gull] = [
        Gull(startX: 0.16, y: 6, speed: 2.2, phase: 0.0),
        Gull(startX: 0.48, y: 9, speed: 1.6, phase: 2.1),
        Gull(startX: 0.78, y: 5, speed: 1.9, phase: 4.3),
    ]

    private static let sandSpecks: [(xFraction: Double, yOffset: Int, tone: Int)] = {
        var rng = SplitMix64(seed: 0x5EA_0001)
        return (0..<46).map { _ in
            (
                xFraction: rng.double(in: 0.01...0.99),
                yOffset: rng.int(in: 1...5),
                tone: rng.int(in: 0...2)
            )
        }
    }()

    // MARK: - Backdrop

    static func drawBackdrop(
        _ canvas: inout Canvas,
        palette: Palette,
        time: Double,
        width: Int
    ) {
        drawSea(&canvas, palette: palette, time: time, width: width)
        drawHeadland(&canvas, palette: palette, width: width)
        drawLighthouse(&canvas, palette: palette, time: time, width: width)
        drawPier(&canvas, palette: palette, width: width)
        drawPalm(&canvas, palette: palette, time: time, width: width)
        drawGulls(&canvas, palette: palette, time: time, width: width)
    }

    private static func drawSea(
        _ canvas: inout Canvas,
        palette: Palette,
        time: Double,
        width: Int
    ) {
        let night = palette.nightness
        let horizon = 17
        let deep = RGB(hex: 0x1E5F73).mixed(with: palette.skyMid, amount: 0.18 + night * 0.38)
        let mid = RGB(hex: 0x2F8290).mixed(with: palette.skyMid, amount: 0.14 + night * 0.36)
        let shallow = RGB(hex: 0x57B0AE).mixed(with: palette.skyMid, amount: 0.12 + night * 0.34)
        let glint = RGB(hex: 0x9FE0DA).mixed(with: palette.skyMid, amount: 0.10 + night * 0.30)

        for y in horizon..<WorldRenderer.groundTop {
            let t = Double(y - horizon) / Double(WorldRenderer.groundTop - horizon)
            let color: RGB
            if t < 0.5 {
                color = .lerp(deep, mid, t * 2)
            } else {
                color = .lerp(mid, shallow, (t - 0.5) * 2)
            }
            canvas.fill(PixelRect(x: 0, y: y, width: width, height: 1), color: color)
        }

        // Two lines of lazy wave crests, offset so they never march in step.
        for row in 0..<3 {
            let y = horizon + 1 + row * 2
            let offset = Int((time * (1.1 + Double(row) * 0.45)).truncatingRemainder(dividingBy: 18))
            for x in stride(from: -18 + offset, to: width, by: 18) {
                let length = 3 + row
                canvas.blend(
                    PixelRect(x: x, y: y, width: length, height: 1),
                    color: glint,
                    amount: 0.20 + Double(row) * 0.05
                )
            }
        }

        // A single bright path under the sun/moon.
        let sparkle = Int((time * 2.4).truncatingRemainder(dividingBy: 9))
        for index in 0..<5 {
            let x = Int(Double(width) * 0.62) + sparkle + index * 3 - 6
            let y = horizon + 2 + index
            canvas.blendPixel(x, y, color: glint, amount: 0.24 + Double(index) * 0.05)
        }
    }

    private static func drawHeadland(
        _ canvas: inout Canvas,
        palette: Palette,
        width: Int
    ) {
        let x = Int(Double(width) * 0.60)
        let base = WorldRenderer.groundTop
        let night = palette.nightness
        let cliff = RGB(hex: 0x244F5C).mixed(with: palette.skyMid, amount: 0.22 + night * 0.35)
        let cliffLight = cliff.mixed(with: .white, amount: 0.10)

        for row in 0..<5 {
            let half = 7 + row * 3
            canvas.fill(
                PixelRect(x: x - half, y: base - 5 + row, width: half * 2, height: 1),
                color: row == 0 ? cliffLight : cliff
            )
        }
        // Two distant palms on the headland.
        for offset in [-3, 4] {
            let px = x + offset
            canvas.drawLine(fromX: px, fromY: base - 5, toX: px - 1, toY: base - 9, thickness: 1, color: cliff)
            canvas.setPixel(px - 2, base - 9, color: cliff)
            canvas.setPixel(px, base - 9, color: cliff)
            canvas.setPixel(px - 1, base - 10, color: cliff)
        }
    }

    private static func drawLighthouse(
        _ canvas: inout Canvas,
        palette: Palette,
        time: Double,
        width: Int
    ) {
        let x = Int(Double(width) * 0.12)
        let base = WorldRenderer.groundTop
        guard x > 8, x + 8 < width else { return }
        let night = palette.nightness
        let wall = RGB(hex: 0xF0E6D6).mixed(with: palette.skyMid, amount: 0.10 + night * 0.30)
        let band = RGB(hex: 0xC94A42).mixed(with: palette.skyMid, amount: 0.10 + night * 0.30)
        let roof = RGB(hex: 0x3C4A55).mixed(with: palette.skyMid, amount: 0.15 + night * 0.35)
        let lamp = RGB(hex: 0xFFD27A)
        let top = base - 11

        // Cliff pedestal.
        canvas.fillEllipse(
            in: PixelRect(x: x - 7, y: base - 3, width: 15, height: 4),
            color: RGB(hex: 0x3B4A45).mixed(with: palette.skyMid, amount: 0.18 + night * 0.35)
        )
        canvas.fill(PixelRect(x: x - 2, y: top + 2, width: 5, height: 8), color: wall)
        canvas.fill(PixelRect(x: x - 2, y: top + 4, width: 5, height: 1), color: band)
        canvas.fill(PixelRect(x: x - 2, y: top + 7, width: 5, height: 1), color: band)
        canvas.fill(PixelRect(x: x - 3, y: top + 1, width: 7, height: 1), color: roof)
        canvas.fill(PixelRect(x: x - 2, y: top, width: 5, height: 1), color: roof)
        canvas.fill(PixelRect(x: x - 1, y: top, width: 3, height: 2), color: lamp)
        canvas.setPixel(x, top, color: lamp.mixed(with: .white, amount: 0.65))
        canvas.setPixel(x - 1, top + 1, color: RGB(hex: 0x5A4326))

        // The beam sweeps slowly; it is almost invisible by day.
        let strength = 0.10 + night * 0.30
        let angle = sin(time * 0.45 + 0.7) * 0.42
        let originX = Double(x)
        let originY = Double(top + 1)
        for step in 1..<34 {
            let distance = Double(step)
            let px = Int((originX + distance * cos(angle)).rounded())
            let py = Int((originY + distance * sin(angle) * 0.35).rounded())
            guard px >= 0, px < width, py >= 0, py < WorldRenderer.groundTop else { continue }
            let fade = (1 - distance / 34) * strength
            canvas.blendPixel(px, py, color: lamp, amount: fade)
            if step.isMultiple(of: 3) {
                canvas.blendPixel(px, py + 1, color: lamp, amount: fade * 0.45)
            }
        }

        if night > 0.25 {
            for dy in -1...1 {
                for dx in -1...1 {
                    canvas.blendPixel(x + dx, top + 1 + dy, color: lamp, amount: 0.10 * night)
                }
            }
        }
    }

    private static func drawPier(
        _ canvas: inout Canvas,
        palette: Palette,
        width: Int
    ) {
        let start = Int(Double(width) * 0.73)
        let end = width - 3
        guard end - start > 18 else { return }
        let night = palette.nightness
        let wood = RGB(hex: 0x8A6044).mixed(with: palette.skyMid, amount: 0.12 + night * 0.35)
        let light = RGB(hex: 0xB08059).mixed(with: palette.skyMid, amount: 0.12 + night * 0.35)
        let dark = RGB(hex: 0x5C3F30).mixed(with: palette.skyMid, amount: 0.12 + night * 0.35)
        let y = 20

        // Three-pixel deck with a lighter cap and dark pilings below.
        canvas.fill(PixelRect(x: start, y: y, width: end - start, height: 3), color: wood)
        canvas.fill(PixelRect(x: start, y: y, width: end - start, height: 1), color: light)
        canvas.fill(PixelRect(x: start, y: y + 2, width: end - start, height: 1), color: dark)
        for x in stride(from: start + 2, to: end, by: 7) {
            canvas.fill(PixelRect(x: x, y: y + 3, width: 1, height: 2), color: dark)
            canvas.setPixel(x, y + 3, color: wood)
        }

        // A simple railing, plus a lamp at the far end.
        canvas.fill(PixelRect(x: start + 2, y: y - 2, width: end - start - 4, height: 1), color: light)
        for x in stride(from: start + 4, to: end - 2, by: 16) {
            canvas.fill(PixelRect(x: x, y: y - 2, width: 1, height: 2), color: wood)
        }
        let lampX = end - 4
        canvas.fill(PixelRect(x: lampX, y: y - 6, width: 1, height: 4), color: dark)
        canvas.fill(PixelRect(x: lampX - 1, y: y - 7, width: 3, height: 2), color: RGB(hex: 0xFFD27A))
        canvas.setPixel(lampX, y - 7, color: RGB(hex: 0xFFF0B0))
        if night > 0.2 {
            for dy in -1...1 {
                for dx in -1...1 {
                    canvas.blendPixel(lampX + dx, y - 7 + dy, color: RGB(hex: 0xFFD27A), amount: 0.08 * night)
                }
            }
        }

        // A little rowboat tied to the near end, with a mast and sail.
        let boatX = start - 10
        let boatY = y + 1
        canvas.fill(PixelRect(x: boatX, y: boatY, width: 8, height: 1), color: dark)
        canvas.fill(PixelRect(x: boatX + 1, y: boatY + 1, width: 6, height: 1), color: wood)
        canvas.setPixel(boatX + 2, boatY, color: light)
        canvas.setPixel(boatX + 6, boatY, color: light)
        canvas.drawLine(fromX: boatX + 4, fromY: boatY, toX: boatX + 4, toY: boatY - 4, thickness: 1, color: dark)
        canvas.fill(PixelRect(x: boatX + 5, y: boatY - 4, width: 2, height: 3), color: palette.cloud.mixed(with: .white, amount: 0.15))
        canvas.drawLine(
            fromX: boatX + 8,
            fromY: boatY,
            toX: start + 1,
            toY: y + 2,
            thickness: 1,
            color: light
        )
    }

    private static func drawPalm(
        _ canvas: inout Canvas,
        palette: Palette,
        time: Double,
        width: Int
    ) {
        let x = Int(Double(width) * 0.88)
        let base = WorldRenderer.groundTop
        let night = palette.nightness
        let trunk = RGB(hex: 0x7A5638).mixed(with: palette.skyMid, amount: 0.12 + night * 0.4)
        let trunkLight = RGB(hex: 0xA57B4F).mixed(with: palette.skyMid, amount: 0.12 + night * 0.4)
        let leaf = RGB(hex: 0x3F8A5C).mixed(with: palette.skyMid, amount: 0.12 + night * 0.42)
        let leafLight = RGB(hex: 0x67AE6C).mixed(with: palette.skyMid, amount: 0.12 + night * 0.42)
        let leafDeep = RGB(hex: 0x2A6547).mixed(with: palette.skyMid, amount: 0.12 + night * 0.42)
        let sway = Int((WorldRenderer.wind(at: time) * 1.4).rounded())
        let topX = x - 6 + sway
        let topY = 6
        let midX = x - 1
        let midY = 15

        // A curved trunk reads as a palm even in silhouette.
        canvas.drawLine(fromX: x, fromY: base, toX: midX, toY: midY, thickness: 2, color: trunk)
        canvas.drawLine(fromX: midX, fromY: midY, toX: topX, toY: topY, thickness: 2, color: trunk)
        for y in stride(from: base - 2, to: topY + 1, by: -2) {
            let t = Double(base - y) / Double(base - topY)
            let px = x + Int((Double(topX - x) * t).rounded())
            canvas.setPixel(px, y, color: trunkLight)
            if y.isMultiple(of: 4) {
                canvas.setPixel(px + 1, y, color: trunkLight)
            }
        }

        let fronds: [(Int, Int)] = [
            (-14, -4), (-16, 2), (-11, 7), (-6, -8),
            (4, -8), (12, -4), (15, 2), (10, 7),
        ]
        for frond in fronds {
            let endX = topX + frond.0
            let endY = topY + frond.1
            let midX2 = topX + frond.0 * 2 / 3
            let midY2 = topY + frond.1 * 2 / 3

            canvas.drawLine(fromX: topX, fromY: topY, toX: midX2, toY: midY2, thickness: 2, color: leafDeep)
            canvas.drawLine(fromX: midX2, fromY: midY2, toX: endX, toY: endY, thickness: 1, color: leaf)
            // Leaflets along the outer half: a palm frond is a fan, not a spoke.
            for step in 1...3 {
                let t = 0.55 + Double(step) * 0.14
                let px = topX + Int((Double(frond.0) * t).rounded())
                let py = topY + Int((Double(frond.1) * t).rounded())
                let offset = frond.1 >= 0 ? -1 : 1
                canvas.setPixel(px, py + offset, color: leafLight)
                canvas.setPixel(px + (frond.0 >= 0 ? 1 : -1), py, color: leafLight)
            }
            canvas.setPixel(endX, endY + (frond.1 > 0 ? 1 : 0), color: leafLight)
        }

        // Coconuts tucked under the crown.
        canvas.setPixel(topX - 1, topY + 2, color: RGB(hex: 0x5A4326))
        canvas.setPixel(topX + 1, topY + 2, color: RGB(hex: 0x5A4326))
        canvas.setPixel(topX, topY + 3, color: RGB(hex: 0x7A5A38))
    }

    private static func drawGulls(
        _ canvas: inout Canvas,
        palette: Palette,
        time: Double,
        width: Int
    ) {
        let night = palette.nightness
        let color = RGB(hex: 0x2E3F4A).mixed(with: palette.skyMid, amount: 0.20 + night * 0.25)
        let span = Double(width) + 120
        for gull in gulls {
            let x = Int(
                ((gull.startX * Double(width) + time * gull.speed)
                    .truncatingRemainder(dividingBy: span) - 40).rounded()
            )
            let y = gull.y + Int((sin(time * 0.6 + gull.phase) * 1.2).rounded())
            guard x > 2, x < width - 2 else { continue }
            let flap = sin(time * 2.2 + gull.phase) > 0
            canvas.setPixel(x, y, color: color)
            canvas.setPixel(x - 1, y + (flap ? -1 : 1), color: color)
            canvas.setPixel(x + 1, y + (flap ? -1 : 1), color: color)
            canvas.setPixel(x + 2, y + (flap ? 0 : 1), color: color)
        }
    }

    // MARK: - Ground

    static func drawGround(
        _ canvas: inout Canvas,
        palette: Palette,
        time: Double,
        width: Int
    ) {
        let top = WorldRenderer.groundTop
        let night = palette.nightness
        canvas.fill(
            PixelRect(x: 0, y: top, width: width, height: WorldRenderer.barHeight - top),
            color: palette.ground
        )
        canvas.fill(PixelRect(x: 0, y: top, width: width, height: 1), color: palette.groundEdge)

        // Wet sand just above the dry beach.
        let wet = palette.groundEdge.mixed(with: RGB(hex: 0x2F8290), amount: 0.28 + night * 0.15)
        canvas.fill(PixelRect(x: 0, y: top, width: width, height: 1), color: wet)

        for speck in sandSpecks {
            let x = Int(speck.xFraction * Double(width))
            let y = top + speck.yOffset
            let color: RGB
            switch speck.tone {
            case 0: color = palette.groundEdge.mixed(with: .white, amount: 0.16)
            case 1: color = palette.ground.mixed(with: .black, amount: 0.10)
            default: color = RGB(hex: 0xD9B98A).mixed(with: palette.skyMid, amount: night * 0.2)
            }
            canvas.blendPixel(x, y, color: color, amount: 0.5)
        }

        drawFoam(&canvas, palette: palette, time: time, width: width)
        drawShells(&canvas, palette: palette, width: width)
        drawDriftwood(&canvas, palette: palette, width: width)
        drawDuneGrass(&canvas, palette: palette, time: time, width: width)
    }

    private static func drawFoam(
        _ canvas: inout Canvas,
        palette: Palette,
        time: Double,
        width: Int
    ) {
        let night = palette.nightness
        let foam = RGB(hex: 0xF6F3E4).mixed(with: palette.skyMid, amount: 0.10 + night * 0.28)
        let shift = Int((time * 1.8).truncatingRemainder(dividingBy: 22))
        for x in stride(from: -22 + shift, to: width, by: 22) {
            let length = 7 + (abs(x) % 5)
            canvas.blend(
                PixelRect(x: x, y: WorldRenderer.groundTop, width: length, height: 1),
                color: foam,
                amount: 0.62
            )
            if x + length + 3 < width {
                canvas.blendPixel(x + length + 3, WorldRenderer.groundTop + 1, color: foam, amount: 0.35)
            }
        }
    }

    private static func drawShells(
        _ canvas: inout Canvas,
        palette: Palette,
        width: Int
    ) {
        let night = palette.nightness
        let shell = RGB(hex: 0xF2D9C4).mixed(with: palette.skyMid, amount: night * 0.3)
        let shellDark = RGB(hex: 0xC98F7A).mixed(with: palette.skyMid, amount: night * 0.3)
        let star = RGB(hex: 0xE88A5A).mixed(with: palette.skyMid, amount: night * 0.3)
        let top = WorldRenderer.groundTop

        // A little scallop.
        let sx = Int(Double(width) * 0.31)
        canvas.fill(PixelRect(x: sx, y: top + 3, width: 4, height: 2), color: shell)
        canvas.setPixel(sx + 1, top + 2, color: shell)
        canvas.setPixel(sx + 2, top + 2, color: shell)
        canvas.setPixel(sx + 1, top + 3, color: shellDark)
        canvas.setPixel(sx + 2, top + 3, color: shellDark)

        // A starfish, five arms.
        let tx = Int(Double(width) * 0.56)
        let ty = top + 4
        for offset in [(-2, 0), (-1, 0), (0, -2), (0, -1), (0, 0), (0, 1), (1, 0), (2, 0)] {
            canvas.setPixel(tx + offset.0, ty + offset.1, color: star)
        }
        canvas.setPixel(tx, ty, color: star.mixed(with: .white, amount: 0.25))

        // A tiny spiral shell.
        let cx = Int(Double(width) * 0.69)
        canvas.fill(PixelRect(x: cx, y: top + 2, width: 3, height: 2), color: shell)
        canvas.setPixel(cx + 1, top + 2, color: shellDark)
    }

    private static func drawDriftwood(
        _ canvas: inout Canvas,
        palette: Palette,
        width: Int
    ) {
        let x = Int(Double(width) * 0.35)
        let y = WorldRenderer.groundTop + 4
        let night = palette.nightness
        let wood = RGB(hex: 0x9B7958).mixed(with: palette.skyMid, amount: night * 0.32)
        let light = RGB(hex: 0xC4A27C).mixed(with: palette.skyMid, amount: night * 0.32)
        let dark = RGB(hex: 0x6A4F3B).mixed(with: palette.skyMid, amount: night * 0.32)
        guard x + 12 < width else { return }

        canvas.fill(PixelRect(x: x, y: y, width: 11, height: 2), color: wood)
        canvas.fill(PixelRect(x: x + 1, y: y, width: 8, height: 1), color: light)
        canvas.setPixel(x + 3, y + 1, color: dark)
        canvas.setPixel(x + 7, y + 1, color: dark)
        canvas.setPixel(x + 9, y, color: light)
        canvas.setPixel(x - 1, y + 1, color: dark)
        canvas.fill(PixelRect(x: x + 2, y: y + 2, width: 8, height: 1), color: dark.mixed(with: palette.ground, amount: 0.3))
    }

    private static func drawDuneGrass(
        _ canvas: inout Canvas,
        palette: Palette,
        time: Double,
        width: Int
    ) {
        let night = palette.nightness
        let base = palette.grass.mixed(with: RGB(hex: 0x9FA86B), amount: 0.4)
            .mixed(with: palette.skyMid, amount: night * 0.35)
        let tip = base.mixed(with: .white, amount: 0.12)
        for fraction in [0.02, 0.06, 0.94, 0.98] {
            let x = Int(fraction * Double(width))
            for blade in 0..<4 {
                let height = 3 + (blade % 2)
                let bend = Int((sin(time * 1.2 + Double(blade) + fraction * 10) * 1.2).rounded())
                canvas.drawLine(
                    fromX: x + blade - 1,
                    fromY: WorldRenderer.groundTop,
                    toX: x + blade - 1 + bend,
                    toY: WorldRenderer.groundTop - height,
                    thickness: 1,
                    color: base
                )
                canvas.setPixel(x + blade - 1 + bend, WorldRenderer.groundTop - height, color: tip)
            }
        }
    }

    // MARK: - Atmosphere

    static func drawSpray(
        _ canvas: inout Canvas,
        palette: Palette,
        time: Double,
        width: Int
    ) {
        let night = palette.nightness
        let foam = RGB(hex: 0xF6F3E4).mixed(with: palette.skyMid, amount: 0.12 + night * 0.28)
        for index in 0..<5 {
            let phase = time * 0.9 + Double(index) * 1.7
            let x = Int(Double(width) * (0.08 + Double(index) * 0.19) + sin(phase) * 4)
            let y = WorldRenderer.groundTop + 2 + (index % 3)
            guard x > 0, x < width else { continue }
            canvas.blendPixel(x, y, color: foam, amount: 0.28)
            if index.isMultiple(of: 2) {
                canvas.blendPixel(x + 1, y - 1, color: foam, amount: 0.18)
            }
        }
    }

    static func drawForeground(
        _ canvas: inout Canvas,
        palette: Palette,
        time: Double,
        width: Int
    ) {
        let night = palette.nightness
        let foam = RGB(hex: 0xF6F3E4).mixed(with: palette.skyMid, amount: 0.10 + night * 0.28)
        for (fraction, length) in [(0.01, 8), (0.90, 10)] {
            let x = Int(fraction * Double(width))
            canvas.blend(
                PixelRect(x: x, y: WorldRenderer.barHeight - 2, width: length, height: 1),
                color: foam,
                amount: 0.45
            )
            canvas.blendPixel(x + length / 2, WorldRenderer.barHeight - 3, color: foam, amount: 0.3)
        }
        // A last gull feather resting on the sand.
        let feather = palette.cloud.mixed(with: .white, amount: 0.3)
        let fx = Int(Double(width) * 0.44)
        canvas.blendPixel(fx, WorldRenderer.barHeight - 2, color: feather, amount: 0.55)
        canvas.blendPixel(fx + 1, WorldRenderer.barHeight - 2, color: feather, amount: 0.35)
    }
}
