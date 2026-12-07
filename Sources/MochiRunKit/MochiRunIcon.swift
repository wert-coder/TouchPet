import Foundation
import TouchPetKit

/// The MochiRun app mark: a running Mochi over a sunset meadow. Like the
/// TouchPet icon it is generated from the same sprite, not drawn separately.
public enum MochiRunIcon {
    public static let size = 32

    private static let skyTop = RGB(hex: 0x3E8FD2)
    private static let skyMid = RGB(hex: 0x8BC3DF)
    private static let skyHorizon = RGB(hex: 0xF4D6A4)
    private static let hill = RGB(hex: 0x4E8A6F)
    private static let hillFar = RGB(hex: 0x6BA48A)
    private static let grass = RGB(hex: 0x4D9158)
    private static let grassEdge = RGB(hex: 0x6BB06C)
    private static let ink = RGB(hex: 0x101820)
    private static let inkSoft = RGB(hex: 0x22303D)
    private static let gold = RGB(hex: 0xF2C14E)
    private static let goldLight = RGB(hex: 0xFFE9A8)

    public static func icon() -> Canvas {
        var canvas = Canvas(width: size, height: size)

        for y in 0..<21 {
            let t = Double(y) / 20
            let color = t < 0.58
                ? RGB.lerp(skyTop, skyMid, t / 0.58)
                : RGB.lerp(skyMid, skyHorizon, (t - 0.58) / 0.42)
            canvas.fill(PixelRect(x: 0, y: y, width: size, height: 1), color: color)
        }

        // A low sun and two soft hills.
        canvas.fillEllipse(
            in: PixelRect(x: 4, y: 4, width: 8, height: 8),
            color: RGB(hex: 0xFFE7A6)
        )
        canvas.fillEllipse(
            in: PixelRect(x: 5, y: 5, width: 6, height: 6),
            color: goldLight
        )

        for x in 0..<size {
            let far = 19 + Int((sin(Double(x) / 7) * 1.5).rounded())
            canvas.fill(
                PixelRect(x: x, y: far, width: 1, height: 22 - far),
                color: hillFar
            )
            let near = 22 + Int((sin(Double(x) / 5 + 1.2) * 1.3).rounded())
            canvas.fill(
                PixelRect(x: x, y: near, width: 1, height: 23 - near),
                color: hill
            )
        }

        canvas.fill(PixelRect(x: 0, y: 22, width: size, height: 10), color: grass)
        canvas.fill(PixelRect(x: 0, y: 22, width: size, height: 1), color: grassEdge)
        canvas.fill(PixelRect(x: 0, y: 30, width: size, height: 2), color: RGB.lerp(grass, ink, 0.3))

        // Speed lines behind the cat.
        canvas.fill(PixelRect(x: 1, y: 20, width: 5, height: 1), color: goldLight)
        canvas.fill(PixelRect(x: 0, y: 24, width: 4, height: 1), color: goldLight)
        canvas.fill(PixelRect(x: 2, y: 27, width: 5, height: 1), color: RGB.lerp(grassEdge, goldLight, 0.35))

        let cat = MochiRunnerSprite.render(.run, phase: 0.24)
        canvas.blit(cat, x: 8, y: 16)

        // A fish worth jumping for, clear of the sun.
        canvas.fillEllipse(in: PixelRect(x: 22, y: 9, width: 6, height: 3), color: gold)
        canvas.setPixel(22, 9, color: RGB(hex: 0xC58E26))
        canvas.setPixel(27, 9, color: RGB(hex: 0xC58E26))
        canvas.setPixel(27, 10, color: gold)
        canvas.setPixel(24, 9, color: goldLight)
        canvas.setPixel(25, 10, color: RGB(hex: 0xC58E26))

        // Rounded macOS icon corners.
        eraseRoundedCorners(&canvas, radius: 6)
        return canvas
    }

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
        let radius = max(0, radius)
        guard radius > 0 else { return }
        for row in 0..<canvas.height {
            let centerY = Double(row) + 0.5
            let cornerDistance: Double
            if centerY < Double(radius) {
                cornerDistance = Double(radius) - centerY
            } else if centerY > Double(canvas.height - radius) {
                cornerDistance = centerY - Double(canvas.height - radius)
            } else {
                cornerDistance = 0
            }
            guard cornerDistance > 0 else { continue }
            let remaining = max(0, Double(radius * radius) - cornerDistance * cornerDistance)
            let inset = Int((Double(radius) - remaining.squareRoot()).rounded(.up))
            for column in 0..<min(inset, canvas.width / 2) {
                canvas.erasePixel(column, row)
                canvas.erasePixel(canvas.width - 1 - column, row)
            }
        }
    }
}
