import Foundation

/// Snowfall Pines: a cold, quiet clearing. The snow palette supplies most of
/// the color; the scene adds layered pines, a frozen pond, a cardinal, an
/// aurora after dark, and a cabin with one warm window.
enum SnowfallPines {
    private struct Flake {
        let xFraction: Double
        let speed: Double
        let phase: Double
        let sway: Double
        let large: Bool
    }

    private static let flakes: [Flake] = {
        var rng = SplitMix64(seed: 0x5A0F_0001)
        return (0..<34).map { _ in
            Flake(
                xFraction: rng.double(in: -0.02...1.02),
                speed: rng.double(in: 0.05...0.13),
                phase: rng.unitDouble(),
                sway: rng.double(in: 0.6...1.8),
                large: rng.unitDouble() > 0.72
            )
        }
    }()

    private static let dryStems: [(xFraction: Double, height: Int)] = {
        var rng = SplitMix64(seed: 0x5A0F_0002)
        return (0..<16).map { _ in
            (xFraction: rng.double(in: 0.01...0.99), height: rng.int(in: 2...4))
        }
    }()

    // MARK: - Backdrop

    static func drawBackdrop(
        _ canvas: inout Canvas,
        palette: Palette,
        time: Double,
        width: Int
    ) {
        drawAurora(&canvas, palette: palette, time: time, width: width)

        for x in 0..<width {
            let top = farTop(x: x)
            if top < WorldRenderer.groundTop {
                canvas.fill(
                    PixelRect(x: x, y: top, width: 1, height: WorldRenderer.groundTop - top),
                    color: palette.hillFar
                )
            }
        }

        // A jagged line of distant pines, already dusted with snow.
        let farPines = [0.04, 0.11, 0.18, 0.27, 0.36, 0.49, 0.58, 0.67, 0.76, 0.88, 0.96]
        for (index, fraction) in farPines.enumerated() {
            let x = Int(fraction * Double(width))
            let base = farTop(x: x) + 2
            let height = 7 + (index % 4)
            drawPine(
                &canvas,
                x: x,
                baseY: base,
                height: height,
                palette: palette,
                dark: 0.52,
                snow: 0.52
            )
        }

        for x in 0..<width {
            let top = nearTop(x: x)
            if top < WorldRenderer.groundTop {
                canvas.fill(
                    PixelRect(x: x, y: top, width: 1, height: WorldRenderer.groundTop - top),
                    color: palette.hillNear
                )
            }
        }

        drawCabin(&canvas, palette: palette, time: time, width: width)

        // Large foreground pines frame the clearing without closing it in.
        drawPine(
            &canvas,
            x: Int(Double(width) * 0.10),
            baseY: WorldRenderer.groundTop + 1,
            height: 17,
            palette: palette,
            dark: 0.66,
            snow: 0.18
        )
        drawPine(
            &canvas,
            x: Int(Double(width) * 0.24),
            baseY: WorldRenderer.groundTop + 1,
            height: 13,
            palette: palette,
            dark: 0.62,
            snow: 0.22
        )
        drawPine(
            &canvas,
            x: Int(Double(width) * 0.40),
            baseY: WorldRenderer.groundTop + 1,
            height: 11,
            palette: palette,
            dark: 0.58,
            snow: 0.38
        )
        drawPine(
            &canvas,
            x: Int(Double(width) * 0.66),
            baseY: WorldRenderer.groundTop + 1,
            height: 10,
            palette: palette,
            dark: 0.56,
            snow: 0.42
        )
        drawPine(
            &canvas,
            x: Int(Double(width) * 0.93),
            baseY: WorldRenderer.groundTop + 1,
            height: 15,
            palette: palette,
            dark: 0.66,
            snow: 0.18
        )
        drawCardinal(&canvas, palette: palette, width: width)
    }

    private static func farTop(x: Int) -> Int {
        let fx = Double(x)
        return Int((20.6 - 2.1 * sin(fx * 0.014 + 1.1) - 1.6 * sin(fx * 0.005 + 2.6)).rounded())
    }

    private static func nearTop(x: Int) -> Int {
        let fx = Double(x)
        return Int((22.8 - 1.5 * sin(fx * 0.020 + 2.2) - 1.0 * sin(fx * 0.008 + 0.7)).rounded())
    }

    private static func drawPine(
        _ canvas: inout Canvas,
        x: Int,
        baseY: Int,
        height: Int,
        palette: Palette,
        dark: Double,
        snow: Double
    ) {
        guard canvas.contains(x: x, y: max(0, baseY - height)) else { return }
        let pine = RGB(hex: 0x18372F)
            .mixed(with: palette.skyMid, amount: palette.nightness * 0.35)
            .mixed(with: .black, amount: dark * 0.4)
        let pineLight = pine.mixed(with: palette.cloud, amount: 0.12)
        let snowCap = RGB(hex: 0xF4FAFC).mixed(with: palette.skyMid, amount: palette.nightness * 0.30)

        for row in 0..<height {
            let t = Double(row) / Double(max(1, height - 1))
            var half = Int((t * t * Double(height) * 0.52).rounded()) + 1
            if row % 4 == 2 {
                half += 1
            }
            let y = baseY - height + row
            canvas.fill(
                PixelRect(x: x - half, y: y, width: half * 2 + 1, height: 1),
                color: row.isMultiple(of: 3) ? pineLight : pine
            )
            // Snow catches on the windward tips and along the branch rows.
            if row.isMultiple(of: 3), half > 0 {
                canvas.setPixel(x - half, y, color: snowCap)
                if snow > 0.3, row.isMultiple(of: 6) {
                    canvas.setPixel(x - half + 1, y, color: snowCap)
                }
            }
        }
        canvas.setPixel(x, baseY - height, color: snowCap)
        canvas.fill(PixelRect(x: x, y: baseY, width: 1, height: 2), color: pine.mixed(with: .black, amount: 0.2))

        if snow > 0.4 {
            for row in stride(from: height / 3, to: height, by: 4) {
                let t = Double(row) / Double(max(1, height - 1))
                let half = Int((t * t * Double(height) * 0.52).rounded()) + 1
                canvas.setPixel(x - half + 1, baseY - height + row, color: snowCap)
            }
        }
    }

    private static func drawCardinal(
        _ canvas: inout Canvas,
        palette: Palette,
        width: Int
    ) {
        let pineX = Int(Double(width) * 0.24)
        let branchY = WorldRenderer.groundTop - 7
        let branchX = pineX + 4
        let bark = RGB(hex: 0x3B2A22).mixed(with: palette.skyMid, amount: palette.nightness * 0.4)
        canvas.drawLine(
            fromX: pineX,
            fromY: branchY,
            toX: branchX + 3,
            toY: branchY - 1,
            thickness: 1,
            color: bark
        )
        let snow = RGB(hex: 0xF4FAFC).mixed(with: palette.skyMid, amount: palette.nightness * 0.3)
        canvas.setPixel(branchX, branchY - 1, color: snow)

        let red = RGB(hex: 0xD94A3A).mixed(with: palette.skyMid, amount: palette.nightness * 0.3)
        let deep = RGB(hex: 0xA72E28).mixed(with: palette.skyMid, amount: palette.nightness * 0.3)
        let beak = RGB(hex: 0xE8A64A)
        let x = branchX + 1
        let y = branchY - 4

        canvas.fill(PixelRect(x: x, y: y, width: 2, height: 2), color: red)
        canvas.setPixel(x + 1, y - 1, color: red)
        canvas.setPixel(x, y - 2, color: red)
        canvas.setPixel(x + 2, y, color: beak)
        canvas.setPixel(x + 1, y + 1, color: deep)
        canvas.setPixel(x - 1, y + 1, color: deep)
        canvas.setPixel(x, y + 2, color: deep)
        canvas.setPixel(x + 1, y - 1, color: RGB(hex: 0x2A1C1A))
    }

    private static func drawCabin(
        _ canvas: inout Canvas,
        palette: Palette,
        time: Double,
        width: Int
    ) {
        let x = Int(Double(width) * 0.80)
        let base = nearTop(x: x) + 1
        guard base > 14, x + 12 < width else { return }
        let night = palette.nightness
        let top = base - 5

        let wall = RGB(hex: 0x7A5A42).mixed(with: palette.skyMid, amount: night * 0.46)
        let wallLight = RGB(hex: 0x9A7554).mixed(with: palette.skyMid, amount: night * 0.46)
        let roof = RGB(hex: 0xE8F1F5).mixed(with: palette.skyMid, amount: night * 0.32)
        let roofEdge = RGB(hex: 0x8FA6B6).mixed(with: palette.skyMid, amount: night * 0.4)
        let window = night > 0.25
            ? RGB(hex: 0xFFD27A)
            : RGB(hex: 0x9CC4CC).mixed(with: palette.skyMid, amount: night * 0.3)

        canvas.fill(PixelRect(x: x - 5, y: top, width: 11, height: 5), color: wall)
        canvas.fill(PixelRect(x: x - 4, y: top, width: 9, height: 1), color: wallLight)
        // Heavy snow on the roof.
        canvas.fill(PixelRect(x: x - 7, y: top - 1, width: 15, height: 1), color: roofEdge)
        canvas.fill(PixelRect(x: x - 6, y: top - 2, width: 13, height: 1), color: roof)
        canvas.fill(PixelRect(x: x - 3, y: top - 3, width: 7, height: 1), color: roof)
        canvas.fill(PixelRect(x: x + 1, y: top + 2, width: 2, height: 3), color: RGB(hex: 0x4A352B))
        canvas.fill(PixelRect(x: x - 3, y: top + 1, width: 2, height: 2), color: window)
        canvas.setPixel(x - 3, top + 1, color: window.mixed(with: .white, amount: 0.5))
        if night > 0.25 {
            for dy in -1...1 {
                for dx in -1...2 {
                    canvas.blendPixel(x - 2 + dx, top + 2 + dy, color: RGB(hex: 0xFFD27A), amount: 0.08 * night)
                }
            }
            canvas.blend(
                PixelRect(x: x - 4, y: base + 1, width: 8, height: 2),
                color: RGB(hex: 0xFFD27A),
                amount: 0.10 * night
            )
        }

        let chimneyX = x + 4
        canvas.fill(PixelRect(x: chimneyX, y: top - 5, width: 2, height: 3), color: wall)
        canvas.setPixel(chimneyX, top - 5, color: roof)
        let smoke = palette.cloud.mixed(with: .white, amount: 0.2)
        for index in 0..<3 {
            let sx = chimneyX + 1 + Int((sin(time * 0.4 + Double(index) * 0.9) * 2).rounded())
            let sy = top - 6 - index * 2
            canvas.blendPixel(sx, sy, color: smoke, amount: 0.34 - Double(index) * 0.08)
        }
    }

    private static func drawAurora(
        _ canvas: inout Canvas,
        palette: Palette,
        time: Double,
        width: Int
    ) {
        let night = palette.nightness
        guard night > 0.28 else { return }
        let bands: [(fraction: Double, phase: Double, color: RGB)] = [
            (0.26, 0.0, RGB(hex: 0x63D6A0)),
            (0.42, 1.7, RGB(hex: 0x55B9C9)),
            (0.58, 3.1, RGB(hex: 0x7FB3D8)),
            (0.74, 4.4, RGB(hex: 0x8F86D8)),
        ]
        for band in bands {
            let base = band.fraction * Double(width)
            for y in 1..<18 {
                let wobble = sin(Double(y) * 0.28 + time * 0.20 + band.phase) * 5
                    + sin(Double(y) * 0.11 - time * 0.13 + band.phase * 1.7) * 3
                let x = Int((base + wobble).rounded())
                let strength = (1 - Double(y) / 20) * night * 0.52
                canvas.blendPixel(x, y, color: band.color, amount: strength)
                canvas.blendPixel(x + 1, y, color: band.color, amount: strength * 0.72)
                canvas.blendPixel(x + 2, y, color: band.color, amount: strength * 0.30)
                if y.isMultiple(of: 3) {
                    canvas.blendPixel(x - 1, y, color: band.color, amount: strength * 0.42)
                }
            }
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

        // Low moonlit drifts give the snow some shape without becoming hills.
        let drift = palette.ground.mixed(with: .white, amount: 0.18)
        let driftShade = palette.groundEdge.mixed(with: palette.hillFar, amount: 0.28)
        for (fraction, driftWidth, driftHeight) in [
            (0.15, 38, 3), (0.39, 52, 2), (0.62, 30, 3), (0.84, 46, 2),
        ] {
            let x = Int(fraction * Double(width))
            canvas.fillEllipse(
                in: PixelRect(x: x, y: top + 2, width: driftWidth, height: driftHeight + 1),
                color: drift
            )
            canvas.fill(
                PixelRect(x: x + 4, y: top + 2 + driftHeight, width: driftWidth - 10, height: 1),
                color: driftShade
            )
        }

        // Wind-carved blue shadows and a few exposed blades.
        let shadow = palette.hillFar.mixed(with: palette.cloud, amount: 0.30)
        for index in stride(from: 4, to: width, by: 19) {
            let length = 4 + (index / 19) % 3
            canvas.blend(
                PixelRect(x: index, y: top + 2 + (index % 3), width: length, height: 1),
                color: shadow,
                amount: 0.30
            )
        }
        for index in stride(from: 9, to: width, by: 23) {
            canvas.blend(
                PixelRect(x: index, y: top + 4, width: 3, height: 1),
                color: shadow,
                amount: 0.22
            )
        }

        drawFrozenPond(&canvas, palette: palette, time: time, width: width)

        for stem in dryStems {
            let x = Int(stem.xFraction * Double(width))
            let color = palette.grass.mixed(with: palette.skyMid, amount: night * 0.4)
            canvas.drawLine(
                fromX: x,
                fromY: top,
                toX: x + (stem.height.isMultiple(of: 2) ? 1 : -1),
                toY: top - stem.height,
                thickness: 1,
                color: color
            )
        }

        for rock in [(0.05, 4, 2), (0.35, 3, 1), (0.58, 5, 2), (0.87, 3, 1)] {
            let x = Int(rock.0 * Double(width))
            let stone = palette.hillFar.mixed(with: palette.groundEdge, amount: 0.55)
            canvas.fillEllipse(
                in: PixelRect(x: x, y: top - rock.2, width: rock.1, height: rock.2 + 1),
                color: stone
            )
            canvas.fill(
                PixelRect(x: x + 1, y: top - rock.2, width: max(1, rock.1 - 2), height: 1),
                color: palette.cloud.mixed(with: palette.ground, amount: 0.25)
            )
        }

        // A trail of paw prints leading in from the left.
        let print = palette.hillFar.mixed(with: palette.cloud, amount: 0.45)
        for index in 0..<7 {
            let x = Int(Double(width) * 0.04) + index * 7
            let y = top + 3 + (index % 2) * 2
            canvas.blendPixel(x, y, color: print, amount: 0.42)
            canvas.blendPixel(x + 1, y, color: print, amount: 0.28)
        }
    }

    private static func drawFrozenPond(
        _ canvas: inout Canvas,
        palette: Palette,
        time: Double,
        width: Int
    ) {
        let x = Int(Double(width) * 0.055)
        let y = WorldRenderer.groundTop + 1
        let pondWidth = min(30, max(18, width / 12))
        guard x + pondWidth < width - 30 else { return }
        let night = palette.nightness
        let rim = palette.groundEdge.mixed(with: palette.hillFar, amount: 0.35)
        let ice = RGB(hex: 0xA9D6DF).mixed(with: palette.skyMid, amount: 0.22 + night * 0.30)
        let glint = RGB(hex: 0xE8FAFD).mixed(with: palette.skyMid, amount: 0.12 + night * 0.24)
        let crack = RGB(hex: 0x7FB5C2).mixed(with: palette.skyMid, amount: 0.20 + night * 0.25)

        canvas.fillEllipse(in: PixelRect(x: x, y: y, width: pondWidth, height: 4), color: rim)
        canvas.fillEllipse(in: PixelRect(x: x + 1, y: y, width: pondWidth - 2, height: 3), color: ice)
        canvas.fill(PixelRect(x: x + 4, y: y + 1, width: pondWidth - 10, height: 1), color: glint)
        canvas.setPixel(x + pondWidth / 2, y + 2, color: crack)
        canvas.setPixel(x + pondWidth / 2 + 1, y + 2, color: crack)
        canvas.setPixel(x + pondWidth / 2 - 3, y + 1, color: crack)
        let shimmer = Int((time * 1.4).truncatingRemainder(dividingBy: Double(pondWidth - 8)))
        canvas.blendPixel(x + 4 + shimmer, y + 2, color: glint, amount: 0.55)
        // Snow on the windward lip.
        canvas.fill(PixelRect(x: x + 2, y: y + 4, width: pondWidth - 6, height: 1), color: palette.groundEdge)
    }

    // MARK: - Atmosphere

    static func drawSnowfall(
        _ canvas: inout Canvas,
        palette: Palette,
        time: Double,
        width: Int
    ) {
        let night = palette.nightness
        let snow = RGB(hex: 0xF4FAFC).mixed(with: palette.skyMid, amount: night * 0.22)
        let breeze = WorldRenderer.wind(at: time)

        for flake in flakes {
            let cycle = time * flake.speed + flake.phase
            let progress = cycle - floor(cycle)
            let y = Int((progress * Double(WorldRenderer.barHeight + 6) - 3).rounded())
            let x = Int(
                (flake.xFraction * Double(width)
                    + sin(time * flake.sway + flake.phase * 6.28) * 2.4
                    + breeze * 2
                ).rounded()
            )
            guard x > 0, x < width, y > 0, y < WorldRenderer.barHeight else { continue }
            let fade = min(1.0, progress * 8, (1 - progress) * 8)
            canvas.blendPixel(x, y, color: snow, amount: max(0.16, fade * 0.85))
            if flake.large {
                canvas.blendPixel(x + 1, y, color: snow, amount: max(0.10, fade * 0.5))
                canvas.blendPixel(x, y + 1, color: snow, amount: max(0.08, fade * 0.35))
            }
        }
    }

    static func drawForeground(
        _ canvas: inout Canvas,
        palette: Palette,
        time: Double,
        width: Int
    ) {
        let snow = palette.ground.mixed(with: .white, amount: 0.28)
        let shadow = palette.hillFar.mixed(with: palette.cloud, amount: 0.4)
        for (fraction, length) in [(0.0, 26), (0.92, 30)] {
            let x = Int(fraction * Double(width))
            canvas.fillEllipse(
                in: PixelRect(x: x - 4, y: WorldRenderer.barHeight - 2, width: length, height: 3),
                color: snow
            )
            canvas.fill(
                PixelRect(x: x + 2, y: WorldRenderer.barHeight - 1, width: length - 8, height: 1),
                color: shadow
            )
        }
        // One or two late flakes in the nearest plane.
        let glint = snow.mixed(with: .white, amount: 0.35)
        for index in 0..<3 {
            let x = Int((0.18 + Double(index) * 0.31) * Double(width))
            let y = WorldRenderer.barHeight - 3 - (index % 2)
            canvas.blendPixel(x, y, color: glint, amount: 0.5)
        }
    }
}
