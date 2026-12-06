import Foundation

/// The small "Autumn Hollow · Pip" plate shown after a pack switch. It is
/// deliberately short-lived and tucked into the top-left corner so the cat
/// stays the thing you look at.
public enum SceneCaption {
    public static let duration: Double = 1.5

    /// 0 at the edges, 1 in the readable middle. Kept separate so the timing is
    /// testable without rendering a frame.
    public static func opacity(at elapsed: Double) -> Double {
        guard elapsed >= 0, elapsed < duration else { return 0 }
        let fadeIn = 0.12
        let fadeOut = 0.30
        if elapsed < fadeIn {
            return elapsed / fadeIn
        }
        if elapsed > duration - fadeOut {
            return max(0, (duration - elapsed) / fadeOut)
        }
        return 1
    }

    public static func text(scene: SceneID, character: PetID) -> String {
        "\(scene.displayName) · \(character.displayName)"
    }

    public static func draw(
        _ text: String,
        accent: RGB,
        into canvas: inout Canvas,
        elapsed: Double,
        originX: Int = 6,
        originY: Int = 2
    ) {
        let strength = opacity(at: elapsed)
        guard strength > 0.01 else { return }

        let scale = 1
        let textWidth = PixelFont.width(of: text, scale: scale)
        let plateWidth = textWidth + 14
        let plateHeight = 11
        guard plateWidth < canvas.width - 8 else { return }

        var plate = Canvas(width: plateWidth, height: plateHeight)
        plate.fillRounded(
            PixelRect(x: 0, y: 0, width: plateWidth, height: plateHeight),
            radius: 3,
            color: RGB(hex: 0x0B1118)
        )
        plate.fill(
            PixelRect(x: 3, y: plateHeight - 2, width: plateWidth - 6, height: 1),
            color: accent
        )
        plate.fill(PixelRect(x: 4, y: 4, width: 2, height: 2), color: accent)
        PixelFont.draw(
            text,
            into: &plate,
            x: 9,
            y: 3,
            scale: scale,
            color: RGB(hex: 0xFFF3D6)
        )

        for y in 0..<plate.height {
            for x in 0..<plate.width where plate.alpha(atX: x, y: y) > 0 {
                guard let color = plate.color(atX: x, y: y) else { continue }
                canvas.blendPixel(
                    originX + x,
                    originY + y,
                    color: color,
                    amount: 0.88 * strength
                )
            }
        }
    }
}
