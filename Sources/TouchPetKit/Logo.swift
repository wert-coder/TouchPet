import Foundation

/// The app mark: a close crop of Mochi's sitting face on a tiny meadow.
/// The icon is drawn from the same sprite rig as the Touch Bar cat, so the
/// brand cannot drift away from the character.
public enum Logo {
    public static let iconSize = 32
    public static let wordmarkSize = PixelSize(width: 1000, height: 300)

    private static let sky = RGB(hex: 0x9CCFE8)
    private static let grass = RGB(hex: 0x6F9E4A)
    private static let horizon = RGB(hex: 0x57833A)
    private static let ink = RGB(hex: 0x0B1118)
    private static let inkEdge = RGB(hex: 0x2A3A4A)
    private static let outline = RGB(hex: 0x3B2A22)
    private static let fur = RGB(hex: 0xE2874B)
    private static let cream = RGB(hex: 0xF5EEE4)
    private static let collar = RGB(hex: 0xB23A3F)
    private static let collarDark = RGB(hex: 0x8E2A31)
    private static let bell = RGB(hex: 0xF2C14E)
    private static let bellShine = RGB(hex: 0xFFE9A8)
    private static let blossom = RGB(hex: 0xE48AA4)
    private static let blossomHeart = RGB(hex: 0xFFE9A8)

    public struct PixelSize: Sendable {
        public let width: Int
        public let height: Int
    }

    /// The 32 × 32 master. The sitting sprite supplies the head so the icon
    /// keeps the exact eyes, muzzle, ears, and calico-free Mochi palette.
    public static func icon() -> Canvas {
        var canvas = Canvas(width: iconSize, height: iconSize)

        // Rounded meadow. The corners are cleared before the cat is placed, so
        // the ears and paws may sit on the edge like a sticker.
        canvas.fillRounded(
            PixelRect(x: 0, y: 0, width: iconSize, height: 22),
            radius: 6,
            color: sky
        )
        canvas.fillRounded(
            PixelRect(x: 0, y: 22, width: iconSize, height: 10),
            radius: 6,
            color: grass
        )
        canvas.fill(PixelRect(x: 0, y: 22, width: iconSize, height: 1), color: horizon)
        eraseRoundedCorners(&canvas, radius: 6)

        // Shoulders and chest sit behind the head.
        canvas.fillRounded(
            PixelRect(x: 3, y: 22, width: 26, height: 10),
            radius: 5,
            color: outline
        )
        canvas.fillRounded(
            PixelRect(x: 4, y: 23, width: 24, height: 9),
            radius: 4,
            color: fur
        )

        var sitting = CatPose()
        sitting.sitting = true
        let sprite = PetSprite.render(
            sitting,
            character: PetCatalog.character(for: .mochi)
        )
        let head = crop(sprite, x: 10, y: 0, width: 15, height: 12).scaled(by: 2)
        canvas.blit(head, x: 1, y: 1)

        // Collar tucks under the chin; the bell is the one warm accent.
        canvas.fill(PixelRect(x: 4, y: 24, width: 24, height: 2), color: collar)
        canvas.fill(PixelRect(x: 4, y: 26, width: 24, height: 1), color: collarDark)
        canvas.setPixel(4, 24, color: collarDark)
        canvas.setPixel(27, 24, color: collarDark)
        canvas.fill(PixelRect(x: 14, y: 25, width: 4, height: 3), color: bell)
        canvas.setPixel(15, 25, color: bellShine)
        canvas.fill(PixelRect(x: 14, y: 28, width: 4, height: 1), color: outline)

        // Chest patch.
        canvas.fillRounded(
            PixelRect(x: 9, y: 27, width: 14, height: 5),
            radius: 2,
            color: cream
        )

        return canvas
    }

    /// A horizontal lockup for the README and release pages. The dark plaque
    /// keeps the wordmark readable in both GitHub themes.
    public static func wordmark() -> Canvas {
        var canvas = Canvas(width: wordmarkSize.width, height: wordmarkSize.height)
        canvas.fillRounded(
            PixelRect(x: 2, y: 2, width: wordmarkSize.width - 4, height: wordmarkSize.height - 4),
            radius: 30,
            color: ink
        )
        canvas.outline(color: inkEdge)

        canvas.blit(icon().scaled(by: 5), x: 44, y: 70)

        let textScale = 14
        let touch = "touch"
        let touchWidth = PixelFont.width(of: touch, scale: textScale)
        PixelFont.draw(
            touch,
            into: &canvas,
            x: 250,
            y: 96,
            scale: textScale,
            color: cream
        )
        PixelFont.draw(
            "pet",
            into: &canvas,
            x: 250 + touchWidth + textScale,
            y: 96,
            scale: textScale,
            color: fur
        )

        PixelFont.draw(
            "a tiny pixel companion",
            into: &canvas,
            x: 252,
            y: 196,
            scale: 3,
            color: sky
        )
        PixelFont.draw(
            "for the touch bar",
            into: &canvas,
            x: 252,
            y: 224,
            scale: 3,
            color: grass
        )

        // A small blossom sprig balances the empty right side.
        canvas.drawLine(
            fromX: 790,
            fromY: 150,
            toX: 900,
            toY: 120,
            thickness: 4,
            color: grass
        )
        for center in [(820, 140), (860, 128), (900, 118)] {
            for offset in [(0, -7), (7, -2), (4, 6), (-4, 6), (-7, -2)] {
                canvas.fillEllipse(
                    in: PixelRect(
                        x: center.0 + offset.0 - 5,
                        y: center.1 + offset.1 - 5,
                        width: 10,
                        height: 10
                    ),
                    color: blossom
                )
            }
            canvas.fillEllipse(
                in: PixelRect(x: center.0 - 3, y: center.1 - 3, width: 6, height: 6),
                color: blossomHeart
            )
        }

        return canvas
    }

    /// Writes the ten PNGs `iconutil` expects. The 16 px slot is a direct
    /// 2:1 sample of the master, not a smooth resize, so it stays crisp.
    public static func iconset() -> [(name: String, canvas: Canvas)] {
        let master = icon()
        let small = downsample(master)
        return [
            ("icon_16x16.png", small),
            ("icon_16x16@2x.png", master),
            ("icon_32x32.png", master),
            ("icon_32x32@2x.png", master.scaled(by: 2)),
            ("icon_128x128.png", master.scaled(by: 4)),
            ("icon_128x128@2x.png", master.scaled(by: 8)),
            ("icon_256x256.png", master.scaled(by: 8)),
            ("icon_256x256@2x.png", master.scaled(by: 16)),
            ("icon_512x512.png", master.scaled(by: 16)),
            ("icon_512x512@2x.png", master.scaled(by: 32)),
        ]
    }

    private static func crop(
        _ canvas: Canvas,
        x: Int,
        y: Int,
        width: Int,
        height: Int
    ) -> Canvas {
        var result = Canvas(width: width, height: height)
        for row in 0..<height {
            for column in 0..<width {
                let sourceX = x + column
                let sourceY = y + row
                guard
                    let color = canvas.color(atX: sourceX, y: sourceY),
                    canvas.alpha(atX: sourceX, y: sourceY) > 0
                else { continue }
                result.setPixel(column, row, color: color)
            }
        }
        return result
    }

    private static func downsample(_ canvas: Canvas) -> Canvas {
        var result = Canvas(width: canvas.width / 2, height: canvas.height / 2)
        for y in 0..<result.height {
            for x in 0..<result.width {
                guard
                    let color = canvas.color(atX: x * 2, y: y * 2),
                    canvas.alpha(atX: x * 2, y: y * 2) > 0
                else { continue }
                result.setPixel(x, y, color: color)
            }
        }
        return result
    }

    private static func eraseRoundedCorners(_ canvas: inout Canvas, radius: Int) {
        let r = max(0, radius)
        guard r > 0 else { return }
        for row in 0..<canvas.height {
            let centerY = Double(row) + 0.5
            let cornerDistance: Double
            if centerY < Double(r) {
                cornerDistance = Double(r) - centerY
            } else if centerY > Double(canvas.height - r) {
                cornerDistance = centerY - Double(canvas.height - r)
            } else {
                cornerDistance = 0
            }
            guard cornerDistance > 0 else { continue }
            let remaining = max(0, Double(r * r) - cornerDistance * cornerDistance)
            let inset = min(
                Int((Double(r) - remaining.squareRoot()).rounded(.up)),
                canvas.width / 2
            )
            for column in 0..<inset {
                canvas.erasePixel(column, row)
                canvas.erasePixel(canvas.width - 1 - column, row)
            }
        }
    }
}
