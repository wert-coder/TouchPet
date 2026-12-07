import Foundation

/// Autumn Hollow: a warm maple clearing. The palette does most of the work;
/// the props that make it its own place are the maple, the hay bale, pumpkins,
/// a crow on the fence, and a jack-o'-lantern that lights up after dusk.
enum AutumnHollow {
    static let trunkFraction = 0.80
    static let canopyLeft = 64
    static let canopyRight = 46
    static let canopyBottom = 17

    private struct Leaf {
        let xFraction: Double
        let startY: Double
        let speed: Double
        let phase: Double
        let flutter: Double
        let tone: Int
        let wide: Bool
    }

    private static let leaves: [Leaf] = {
        var rng = SplitMix64(seed: 0xA07A_0001)
        return (0..<22).map { _ in
            Leaf(
                xFraction: rng.double(in: 0.48...1.02),
                startY: rng.double(in: 1...8),
                speed: rng.double(in: 0.10...0.20),
                phase: rng.unitDouble(),
                flutter: rng.double(in: 1.5...5.0),
                tone: rng.int(in: 0...3),
                wide: rng.unitDouble() > 0.45
            )
        }
    }()

    private static let litter: [(xFraction: Double, yOffset: Int, tone: Int, wide: Bool)] = {
        var rng = SplitMix64(seed: 0xA07A_0002)
        return (0..<44).map { _ in
            (
                xFraction: rng.double(in: 0.01...0.99),
                yOffset: rng.int(in: 0...5),
                tone: rng.int(in: 0...3),
                wide: rng.unitDouble() > 0.55
            )
        }
    }()

    private static let tufts: [(xFraction: Double, height: Int, phase: Double)] = {
        var rng = SplitMix64(seed: 0xA07A_0003)
        return (0..<30).map { _ in
            (
                xFraction: rng.double(in: 0.02...0.98),
                height: rng.int(in: 2...4),
                phase: rng.double(in: 0...6.283)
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
        let night = palette.nightness

        for x in 0..<width {
            let top = farTop(x: x)
            if top < WorldRenderer.groundTop {
                canvas.fill(
                    PixelRect(x: x, y: top, width: 1, height: WorldRenderer.groundTop - top),
                    color: palette.hillFar
                )
            }
        }

        // A few muted maples on the ridge give the horizon depth.
        let distant = [0.06, 0.17, 0.29, 0.44, 0.57, 0.70, 0.90]
        for (index, fraction) in distant.enumerated() {
            let x = Int(fraction * Double(width))
            let base = farTop(x: x) + 2
            let trunk = palette.hillNear.mixed(with: .black, amount: 0.22)
            let crown = RGB(hex: index.isMultiple(of: 2) ? 0xB9682F : 0x9B4A2A)
                .mixed(with: palette.skyMid, amount: night * 0.55)
                .mixed(with: palette.hillFar, amount: 0.25)
            canvas.fill(PixelRect(x: x, y: base - 3, width: 1, height: 3), color: trunk)
            canvas.fillEllipse(in: PixelRect(x: x - 3, y: base - 6, width: 7, height: 4), color: crown)
            canvas.fillEllipse(in: PixelRect(x: x - 1, y: base - 7, width: 4, height: 3), color: crown)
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
    }

    /// Called after the ground so the trunk base and its shadow sit over the
    /// leaf litter instead of disappearing beneath it.
    static func drawTree(
        _ canvas: inout Canvas,
        palette: Palette,
        time: Double,
        width: Int,
        shakeOffset: Int = 0
    ) {
        drawMaple(
            &canvas,
            palette: palette,
            time: time,
            width: width,
            shakeOffset: shakeOffset
        )
    }

    static func drawCanopyBurst(
        _ canvas: inout Canvas,
        palette: Palette,
        shake: CanopyShake?,
        width: Int
    ) {
        let trunkX = Int(Double(width) * trunkFraction)
        CanopyBurst.draw(
            &canvas,
            style: .leaf,
            palette: palette,
            shake: shake,
            originX: trunkX - canopyLeft,
            canopyWidth: canopyLeft + canopyRight,
            canopyTop: 0,
            canopyBottom: canopyBottom
        )
    }

    static func canopyHitRegion(width: Int) -> ClosedRange<Int> {
        let trunkX = Int(Double(width) * trunkFraction)
        return (trunkX - canopyLeft) ... (trunkX + canopyRight)
    }

    private static func farTop(x: Int) -> Int {
        let fx = Double(x)
        return Int((20.3 - 2.2 * sin(fx * 0.012 + 2.4) - 1.4 * sin(fx * 0.004 + 0.8)).rounded())
    }

    private static func nearTop(x: Int) -> Int {
        let fx = Double(x)
        return Int((22.6 - 1.4 * sin(fx * 0.018 + 0.6) - 0.9 * sin(fx * 0.007 + 2.8)).rounded())
    }

    private static func drawMaple(
        _ canvas: inout Canvas,
        palette: Palette,
        time: Double,
        width: Int,
        shakeOffset: Int = 0
    ) {
        let night = palette.nightness
        let sway = Int((WorldRenderer.wind(at: time) * 1.8).rounded()) + shakeOffset
        let trunkX = Int(Double(width) * trunkFraction)

        let bark = RGB(hex: 0x5B3A28).mixed(with: .black, amount: 0.08 + night * 0.45)
        let barkLight = RGB(hex: 0x8A5B3C).mixed(with: .black, amount: 0.05 + night * 0.45)
        let barkDark = RGB(hex: 0x3E271D).mixed(with: .black, amount: 0.05 + night * 0.45)

        // Roots and a leaning trunk. The lean keeps it from mirroring the cherry.
        canvas.drawLine(fromX: trunkX + 1, fromY: 23, toX: trunkX - 4, toY: 11, thickness: 4, color: bark)
        canvas.drawLine(fromX: trunkX + 1, fromY: 23, toX: trunkX - 3, toY: 12, thickness: 1, color: barkLight)
        canvas.drawLine(fromX: trunkX, fromY: 23, toX: trunkX - 7, toY: 23, thickness: 2, color: barkDark)
        canvas.drawLine(fromX: trunkX + 2, fromY: 23, toX: trunkX + 8, toY: 23, thickness: 2, color: barkDark)

        // Three main limbs fan into the crown and stay visible at its lower edge.
        canvas.drawLine(fromX: trunkX - 4, fromY: 12, toX: trunkX - 28, toY: 6, thickness: 2, color: bark)
        canvas.drawLine(fromX: trunkX - 3, fromY: 11, toX: trunkX + 16, toY: 5, thickness: 2, color: bark)
        canvas.drawLine(fromX: trunkX - 3, fromY: 11, toX: trunkX + 2, toY: 2, thickness: 2, color: bark)
        canvas.drawLine(fromX: trunkX - 28, fromY: 6, toX: trunkX - 48, toY: 4, thickness: 1, color: bark)
        canvas.drawLine(fromX: trunkX - 28, fromY: 6, toX: trunkX - 40, toY: 9, thickness: 1, color: bark)
        canvas.drawLine(fromX: trunkX + 16, fromY: 5, toX: trunkX + 34, toY: 3, thickness: 1, color: bark)

        struct Puff {
            let dx: Int
            let y: Int
            let rx: Int
            let ry: Int
        }

        let back: [Puff] = [
            Puff(dx: -44, y: 6, rx: 5, ry: 3),
            Puff(dx: -32, y: 3, rx: 5, ry: 3),
            Puff(dx: -19, y: 1, rx: 5, ry: 3),
            Puff(dx: -6, y: 0, rx: 5, ry: 3),
            Puff(dx: 8, y: 0, rx: 5, ry: 3),
            Puff(dx: 21, y: 2, rx: 5, ry: 3),
            Puff(dx: 33, y: 4, rx: 5, ry: 3),
            Puff(dx: 43, y: 7, rx: 4, ry: 2),
            Puff(dx: -40, y: 11, rx: 5, ry: 2),
            Puff(dx: -25, y: 13, rx: 4, ry: 2),
            Puff(dx: -10, y: 14, rx: 4, ry: 2),
            Puff(dx: 6, y: 14, rx: 4, ry: 2),
            Puff(dx: 21, y: 12, rx: 4, ry: 2),
            Puff(dx: 35, y: 10, rx: 4, ry: 2),
        ]
        let front: [Puff] = [
            Puff(dx: -46, y: 8, rx: 4, ry: 2),
            Puff(dx: -38, y: 5, rx: 4, ry: 2),
            Puff(dx: -27, y: 3, rx: 4, ry: 2),
            Puff(dx: -16, y: 2, rx: 4, ry: 2),
            Puff(dx: -4, y: 1, rx: 4, ry: 2),
            Puff(dx: 8, y: 2, rx: 4, ry: 2),
            Puff(dx: 20, y: 3, rx: 4, ry: 2),
            Puff(dx: 31, y: 5, rx: 4, ry: 2),
            Puff(dx: 40, y: 8, rx: 3, ry: 2),
            Puff(dx: -34, y: 9, rx: 4, ry: 2),
            Puff(dx: -20, y: 10, rx: 4, ry: 2),
            Puff(dx: -6, y: 11, rx: 4, ry: 2),
            Puff(dx: 8, y: 10, rx: 4, ry: 2),
            Puff(dx: 22, y: 9, rx: 4, ry: 2),
            Puff(dx: -28, y: 6, rx: 3, ry: 2),
            Puff(dx: -12, y: 5, rx: 3, ry: 2),
            Puff(dx: 2, y: 5, rx: 3, ry: 2),
            Puff(dx: 16, y: 6, rx: 3, ry: 2),
        ]

        let deep = RGB(hex: 0x8A3B22).mixed(with: palette.skyMid, amount: night * 0.52)
        let shadow = RGB(hex: 0xB95526).mixed(with: palette.skyMid, amount: night * 0.50)
        let body = RGB(hex: 0xD9742D).mixed(with: palette.skyMid, amount: night * 0.48)
        let light = RGB(hex: 0xEE9B3E).mixed(with: palette.skyMid, amount: night * 0.46)
        let highlight = RGB(hex: 0xF8C766).mixed(with: palette.skyMid, amount: 0.16 + night * 0.40)
        let crimson = RGB(hex: 0xA9402C).mixed(with: palette.skyMid, amount: night * 0.50)

        let cx = trunkX + sway
        // A soft interior mass fills the gaps between puffs without showing a
        // hard ellipse of its own.
        canvas.fillEllipse(in: PixelRect(x: cx - 38, y: 3, width: 78, height: 10), color: deep)

        func drawPuff(_ puff: Puff) {
            let px = cx + puff.dx
            let py = puff.y
            let rx = puff.rx
            let ry = puff.ry
            canvas.fillEllipse(
                in: PixelRect(x: px - rx + 1, y: py - ry + 1, width: rx * 2, height: ry * 2),
                color: deep
            )
            canvas.fillEllipse(
                in: PixelRect(x: px - rx, y: py - ry, width: rx * 2, height: ry * 2),
                color: body
            )
            canvas.fillEllipse(
                in: PixelRect(x: px - rx + 2, y: py - ry + 1, width: max(1, rx * 2 - 3), height: max(1, ry * 2 - 1)),
                color: light
            )
            canvas.setPixel(px - rx + 2, py - ry + 1, color: highlight)
            canvas.setPixel(px + 1, py - ry + 1, color: highlight)
            canvas.setPixel(px + rx - 2, py - ry + 1, color: highlight)
            canvas.setPixel(px - 2, py + ry - 1, color: crimson)
            canvas.setPixel(px + rx - 2, py + ry - 1, color: crimson)
        }

        for puff in back {
            drawPuff(puff)
        }
        for puff in front {
            drawPuff(puff)
        }

        // Small hanging clusters break the lower silhouette.
        for dx in [-24, -4, 18] {
            canvas.fillEllipse(in: PixelRect(x: cx + dx, y: 15, width: 6, height: 3), color: shadow)
            canvas.fillEllipse(in: PixelRect(x: cx + dx + 1, y: 15, width: 4, height: 2), color: body)
        }

        // Loose leaves just past the silhouette.
        for (index, offset) in [(-64, 7), (-40, 2), (-12, 1), (18, 2), (46, 6)].enumerated() {
            let color = index.isMultiple(of: 2) ? light : crimson
            canvas.setPixel(trunkX + offset.0 + sway, offset.1, color: color)
            canvas.setPixel(trunkX + offset.0 + sway + 1, offset.1, color: highlight)
        }

        // The shadow is part of the tree layer so the ground litter sits under it.
        canvas.fillEllipse(
            in: PixelRect(x: trunkX - 22, y: WorldRenderer.groundTop, width: 44, height: 3),
            color: palette.ground.mixed(with: .black, amount: 0.26)
        )
    }

    // MARK: - Ground

    static func drawGround(
        _ canvas: inout Canvas,
        palette: Palette,
        time: Double,
        width: Int
    ) {
        let night = palette.nightness
        let top = WorldRenderer.groundTop
        canvas.fill(
            PixelRect(x: 0, y: top, width: width, height: WorldRenderer.barHeight - top),
            color: palette.ground
        )
        canvas.fill(PixelRect(x: 0, y: top, width: width, height: 1), color: palette.groundEdge)

        // Leaf litter first, then grass and props.
        let tones = [
            RGB(hex: 0xF0B24E).mixed(with: palette.skyMid, amount: night * 0.5),
            RGB(hex: 0xD9742D).mixed(with: palette.skyMid, amount: night * 0.5),
            RGB(hex: 0xB94A2E).mixed(with: palette.skyMid, amount: night * 0.5),
            RGB(hex: 0x8F3A25).mixed(with: palette.skyMid, amount: night * 0.5),
        ]
        for leaf in litter {
            let x = Int(leaf.xFraction * Double(width))
            let y = top + leaf.yOffset
            canvas.blendPixel(x, y, color: tones[leaf.tone], amount: 0.78)
            if leaf.wide {
                canvas.blendPixel(x + 1, y, color: tones[(leaf.tone + 1) % tones.count], amount: 0.52)
            }
        }

        drawFence(&canvas, palette: palette, width: width)
        drawPumpkins(&canvas, palette: palette, width: width)
        drawHayBale(&canvas, palette: palette, width: width)
        drawCrow(&canvas, palette: palette, width: width)
        drawMushrooms(&canvas, palette: palette, width: width)

        let breeze = WorldRenderer.wind(at: time)
        let grass = palette.grass.mixed(with: RGB(hex: 0xC08A3F), amount: 0.38)
        for tuft in tufts {
            let x = Int(tuft.xFraction * Double(width))
            for index in -1...1 {
                let height = max(1, tuft.height - abs(index))
                let bend = Int((breeze * 0.7 + sin(time * 1.1 + tuft.phase + Double(index)) * 0.5).rounded())
                canvas.drawLine(
                    fromX: x + index,
                    fromY: top - 1,
                    toX: x + index + bend,
                    toY: top - height,
                    thickness: 1,
                    color: grass.mixed(with: .black, amount: index == 0 ? 0.10 : 0.22)
                )
            }
        }

        for rock in [(0.36, 3, 2), (0.66, 4, 3), (0.78, 2, 1)] {
            let x = Int(rock.0 * Double(width))
            let stone = palette.hillFar.mixed(with: palette.ground, amount: 0.4)
            canvas.fillEllipse(
                in: PixelRect(x: x, y: top - rock.2, width: rock.1, height: rock.2 + 1),
                color: stone
            )
            canvas.setPixel(x + 1, top - rock.2, color: stone.mixed(with: .white, amount: 0.18))
        }
    }

    private static func drawFence(
        _ canvas: inout Canvas,
        palette: Palette,
        width: Int
    ) {
        let start = Int(Double(width) * 0.035)
        let end = Int(Double(width) * 0.20)
        guard end - start >= 10 else { return }
        let night = palette.nightness
        let wood = RGB(hex: 0x8B6844).mixed(with: palette.skyMid, amount: night * 0.45)
        let light = RGB(hex: 0xB38A5C).mixed(with: palette.skyMid, amount: night * 0.45)
        let top = WorldRenderer.groundTop - 5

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

    private static func drawCrow(
        _ canvas: inout Canvas,
        palette: Palette,
        width: Int
    ) {
        let start = Int(Double(width) * 0.035)
        let end = Int(Double(width) * 0.20)
        guard end - start >= 10 else { return }
        let gap = max(2, (end - start) / 4)
        let x = start + gap * 2
        let y = WorldRenderer.groundTop - 10
        let night = palette.nightness
        let black = RGB(hex: 0x241F26).mixed(with: palette.skyMid, amount: night * 0.25)
        let sheen = RGB(hex: 0x4A4252).mixed(with: palette.skyMid, amount: night * 0.25)

        canvas.fill(PixelRect(x: x, y: y, width: 4, height: 2), color: black)
        canvas.setPixel(x + 4, y - 1, color: black)
        canvas.setPixel(x + 5, y - 1, color: black)
        canvas.setPixel(x + 6, y - 1, color: RGB(hex: 0xD9A24E))
        canvas.setPixel(x + 4, y - 2, color: sheen)
        canvas.setPixel(x + 1, y + 1, color: sheen)
        canvas.fill(PixelRect(x: x - 3, y: y + 1, width: 3, height: 1), color: black)
        canvas.setPixel(x - 3, y, color: black)
        canvas.setPixel(x + 1, y + 2, color: black)
        canvas.setPixel(x + 2, y + 2, color: black)
        canvas.setPixel(x + 4, y - 2, color: RGB(hex: 0xE8C15A))
    }

    private static func drawPumpkins(
        _ canvas: inout Canvas,
        palette: Palette,
        width: Int
    ) {
        let night = palette.nightness
        drawPumpkin(
            &canvas,
            x: Int(Double(width) * 0.24),
            y: WorldRenderer.groundTop - 4,
            width: 8,
            height: 5,
            palette: palette,
            lit: false
        )
        drawPumpkin(
            &canvas,
            x: Int(Double(width) * 0.30),
            y: WorldRenderer.groundTop - 3,
            width: 6,
            height: 4,
            palette: palette,
            lit: false
        )
        drawPumpkin(
            &canvas,
            x: Int(Double(width) * 0.92),
            y: WorldRenderer.groundTop - 5,
            width: 9,
            height: 6,
            palette: palette,
            lit: night > 0.3
        )
    }

    private static func drawPumpkin(
        _ canvas: inout Canvas,
        x: Int,
        y: Int,
        width: Int,
        height: Int,
        palette: Palette,
        lit: Bool
    ) {
        let night = palette.nightness
        let orange = RGB(hex: 0xE07A2F).mixed(with: palette.skyMid, amount: night * 0.45)
        let deep = RGB(hex: 0xA94A22).mixed(with: palette.skyMid, amount: night * 0.45)
        let light = RGB(hex: 0xF2A24A).mixed(with: palette.skyMid, amount: night * 0.42)
        let stem = RGB(hex: 0x5D6B35).mixed(with: palette.skyMid, amount: night * 0.4)

        canvas.fillEllipse(in: PixelRect(x: x, y: y, width: width, height: height), color: orange)
        canvas.fillEllipse(in: PixelRect(x: x + 1, y: y, width: max(1, width - 2), height: height - 1), color: light)
        for ridge in stride(from: x + 2, to: x + width - 1, by: 3) {
            canvas.fill(PixelRect(x: ridge, y: y + 1, width: 1, height: height - 2), color: deep)
        }
        canvas.fill(PixelRect(x: x + width / 2, y: y - 1, width: 1, height: 2), color: stem)
        canvas.setPixel(x + width / 2 + 1, y - 1, color: stem.mixed(with: .white, amount: 0.12))

        guard lit else { return }
        let glow = RGB(hex: 0xFFD36E)
        canvas.setPixel(x + 2, y + 1, color: glow)
        canvas.setPixel(x + width - 3, y + 1, color: glow)
        canvas.fill(PixelRect(x: x + 3, y: y + 3, width: width - 6, height: 1), color: glow)
        canvas.setPixel(x + width / 2, y + 3, color: deep)
        for dy in -1...1 {
            for dx in -2...2 where abs(dx) + abs(dy) <= 3 {
                canvas.blendPixel(x + width / 2 + dx, y + height / 2 + dy, color: glow, amount: 0.06)
            }
        }
    }

    private static func drawHayBale(
        _ canvas: inout Canvas,
        palette: Palette,
        width: Int
    ) {
        let x = Int(Double(width) * 0.42)
        let y = WorldRenderer.groundTop - 6
        let baleWidth = min(18, max(10, width / 26))
        guard x + baleWidth < width - 2 else { return }
        let night = palette.nightness
        let hay = RGB(hex: 0xD8A64C).mixed(with: palette.skyMid, amount: night * 0.45)
        let light = RGB(hex: 0xF0C873).mixed(with: palette.skyMid, amount: night * 0.42)
        let dark = RGB(hex: 0xA9792F).mixed(with: palette.skyMid, amount: night * 0.45)

        canvas.fillRounded(
            PixelRect(x: x, y: y, width: baleWidth, height: 6),
            radius: 1,
            color: hay
        )
        canvas.fill(PixelRect(x: x + 1, y: y, width: baleWidth - 2, height: 1), color: light)
        canvas.fill(PixelRect(x: x + 2, y: y + 2, width: baleWidth - 4, height: 1), color: dark)
        canvas.fill(PixelRect(x: x + 2, y: y + 4, width: baleWidth - 4, height: 1), color: dark)
        canvas.fill(PixelRect(x: x + baleWidth - 2, y: y + 1, width: 1, height: 4), color: dark)
        for offset in stride(from: 3, to: baleWidth - 3, by: 4) {
            canvas.setPixel(x + offset, y + 1, color: light)
            canvas.setPixel(x + offset + 1, y + 4, color: light)
        }
        canvas.setPixel(x - 1, y + 5, color: hay)
        canvas.setPixel(x + baleWidth, y + 5, color: hay)
    }

    private static func drawMushrooms(
        _ canvas: inout Canvas,
        palette: Palette,
        width: Int
    ) {
        let night = palette.nightness
        let stem = RGB(hex: 0xF0DFC0).mixed(with: palette.skyMid, amount: night * 0.45)
        let cap = RGB(hex: 0xD95B55).mixed(with: palette.skyMid, amount: night * 0.45)
        for fraction in [0.55, 0.59, 0.70] {
            let x = Int(Double(width) * fraction)
            let y = WorldRenderer.groundTop
            canvas.fill(PixelRect(x: x, y: y - 2, width: 1, height: 2), color: stem)
            canvas.fill(PixelRect(x: x - 1, y: y - 3, width: 3, height: 1), color: cap)
            canvas.setPixel(x, y - 4, color: cap)
        }
    }

    // MARK: - Atmosphere

    static func drawFallingLeaves(
        _ canvas: inout Canvas,
        palette: Palette,
        time: Double,
        width: Int
    ) {
        let night = palette.nightness
        let tones = [
            RGB(hex: 0xF0B24E).mixed(with: palette.skyMid, amount: night * 0.48),
            RGB(hex: 0xE07A2F).mixed(with: palette.skyMid, amount: night * 0.48),
            RGB(hex: 0xB94A2E).mixed(with: palette.skyMid, amount: night * 0.48),
            RGB(hex: 0x8F3A25).mixed(with: palette.skyMid, amount: night * 0.48),
        ]
        let breeze = WorldRenderer.wind(at: time)
        let ground = Double(WorldRenderer.groundTop - 1)

        for leaf in leaves {
            let cycle = time * leaf.speed + leaf.phase
            let progress = cycle - floor(cycle)
            guard progress < 0.94 else { continue }
            let startX = leaf.xFraction * Double(width)
            let fall = leaf.startY + (ground - leaf.startY) * progress
            let flutter = sin(time * 1.7 + leaf.phase * 6.28) * leaf.flutter
            let drift = breeze * pow(progress, 1.3) * 26
            let x = Int((startX + flutter + drift).rounded())
            let y = Int((fall + sin(time * 2.1 + leaf.phase * 4) * 0.8).rounded())
            guard x > 0, x < width - 1, y > 0, y < WorldRenderer.barHeight else { continue }
            let fade = min(1.0, progress * 10, (0.94 - progress) * 14)
            canvas.blendPixel(x, y, color: tones[leaf.tone], amount: max(0.12, fade))
            if leaf.wide {
                canvas.blendPixel(x + 1, y, color: tones[(leaf.tone + 1) % tones.count], amount: max(0.08, fade * 0.6))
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
        let color = RGB(hex: 0xB07A37)
            .mixed(with: palette.skyMid, amount: night * 0.5)
            .mixed(with: .black, amount: 0.25)
        let light = color.mixed(with: .white, amount: 0.16)
        for (index, fraction) in [0.02, 0.10, 0.31, 0.52, 0.69, 0.88, 0.97].enumerated() {
            let x = Int(fraction * Double(width))
            let bend = Int((sin(time * 1.2 + Double(index) * 1.3) * 0.8).rounded())
            canvas.drawLine(
                fromX: x,
                fromY: WorldRenderer.barHeight - 1,
                toX: x + bend,
                toY: WorldRenderer.barHeight - 2 - (index % 2),
                thickness: 1,
                color: color
            )
            canvas.setPixel(x + bend, WorldRenderer.barHeight - 2 - (index % 2), color: light)
        }
    }
}
