import Foundation

/// Everything the cat renderer needs to draw one frame.
public struct CatPose: Equatable, Sendable {
    public enum Eyes: Equatable, Sendable {
        case open
        case blink
        case happy
        case closed
    }

    public var sitting = false
    public var sleeping = false
    public var moving = false
    /// Walk cycle progress in `0..<1`.
    public var walkPhase: Double = 0
    /// `1` faces right, `-1` faces left.
    public var facing: Int = 1
    public var eyes: Eyes = .open
    /// Tail sway in pixels, usually a slow sine.
    public var tailSway: Double = 0

    public init() {}
}

/// A ginger tabby drawn procedurally into a 30×22 transparent canvas, then
/// outlined. Keeping the cat as code (rather than a sprite sheet) makes new
/// poses cheap and keeps the repository asset-free.
///
/// The proportions are deliberately kittenish: a wide head, short legs, big
/// eye, and a tail carried high. At Touch Bar scale that reads friendlier
/// than an anatomically correct cat.
public enum CatSprite {
    public static let width = 30
    public static let height = 22
    /// The row that touches the ground when standing or sitting.
    public static let baselineRow = 21

    public static func render(_ pose: CatPose) -> Canvas {
        var canvas = Canvas(width: width, height: height)
        if pose.sleeping {
            drawSleeping(&canvas, pose: pose)
        } else if pose.sitting {
            drawSitting(&canvas, pose: pose)
        } else {
            drawStanding(&canvas, pose: pose)
        }
        canvas.outline(color: outline)

        if !pose.sleeping {
            let headX = pose.sitting ? 14 : 15
            let headTop = 3
            drawWhiskers(canvas: &canvas, headX: headX, headTop: headTop)
        }
        return canvas
    }

    // MARK: - Poses

    private static func drawStanding(_ canvas: inout Canvas, pose: CatPose) {
        let phase = pose.moving ? pose.walkPhase : 0.25
        // The body rises a touch on each step while the paws stay planted.
        let bob = pose.moving && sin(phase * 2 * .pi) > 0 ? -1 : 0
        let backLifted = pose.moving && phase < 0.5
        let frontLifted = pose.moving && phase >= 0.5

        drawTail(canvas: &canvas, pose: pose, hipX: 9, hipY: 14 + bob)

        // Far pair first, then the body, then the near pair. Four short legs
        // make the trot readable without turning the cat into a spider.
        drawLeg(canvas: &canvas, x: 9, lifted: backLifted, far: true)
        drawLeg(canvas: &canvas, x: 18, lifted: frontLifted, far: true)

        canvas.fillRounded(
            PixelRect(x: 8, y: 10 + bob, width: 15, height: 9),
            radius: 4,
            color: fur
        )
        // Back stripes.
        canvas.fill(PixelRect(x: 11, y: 11 + bob, width: 1, height: 2), color: stripe)
        canvas.fill(PixelRect(x: 13, y: 10 + bob, width: 1, height: 2), color: stripe)
        canvas.fill(PixelRect(x: 15, y: 11 + bob, width: 1, height: 1), color: stripe)

        // Cream chest.
        canvas.fillRounded(
            PixelRect(x: 17, y: 13 + bob, width: 5, height: 5),
            radius: 2,
            color: cream
        )

        drawLeg(canvas: &canvas, x: 12, lifted: backLifted, far: false)
        drawLeg(canvas: &canvas, x: 21, lifted: frontLifted, far: false)

        drawHead(canvas: &canvas, pose: pose, headX: 15, headTop: 3 + bob)
        drawCollar(canvas: &canvas, headX: 15, y: 13 + bob)
    }

    private static func drawSitting(_ canvas: inout Canvas, pose: CatPose) {
        let headTop = 3

        // Haunch, body, and tidy front legs.
        canvas.fillRounded(PixelRect(x: 9, y: 14, width: 7, height: 7), radius: 3, color: furDark)
        canvas.fillRounded(PixelRect(x: 11, y: 11, width: 13, height: 10), radius: 4, color: fur)
        canvas.fillRounded(PixelRect(x: 17, y: 13, width: 5, height: 7), radius: 2, color: cream)
        canvas.fillRounded(PixelRect(x: 18, y: 17, width: 3, height: 4), radius: 1, color: fur)
        canvas.fill(PixelRect(x: 18, y: 20, width: 3, height: 1), color: cream)
        canvas.fillRounded(PixelRect(x: 13, y: 16, width: 4, height: 5), radius: 2, color: fur)
        canvas.fill(PixelRect(x: 13, y: 20, width: 3, height: 1), color: cream)

        canvas.fill(PixelRect(x: 13, y: 12, width: 1, height: 2), color: stripe)
        canvas.fill(PixelRect(x: 15, y: 11, width: 1, height: 2), color: stripe)

        drawHead(canvas: &canvas, pose: pose, headX: 14, headTop: headTop)
        drawCurledTail(canvas: &canvas, sway: pose.tailSway)
        drawCollar(canvas: &canvas, headX: 14, y: 13)
    }

    private static func drawSleeping(_ canvas: inout Canvas, pose: CatPose) {
        // Curled body.
        canvas.fillRounded(PixelRect(x: 4, y: 13, width: 16, height: 7), radius: 3, color: fur)
        canvas.fillRounded(PixelRect(x: 5, y: 16, width: 5, height: 3), radius: 1, color: furDark)
        canvas.fill(PixelRect(x: 9, y: 14, width: 2, height: 1), color: stripe)
        canvas.fill(PixelRect(x: 12, y: 13, width: 1, height: 2), color: stripe)

        // Head resting on the paws, with a softer, rounder cheek.
        let headTop = 11
        canvas.fillRounded(PixelRect(x: 15, y: headTop, width: 11, height: 8), radius: 3, color: fur)
        drawEar(canvas: &canvas, x: 16, headTop: headTop, inner: false)
        drawEar(canvas: &canvas, x: 22, headTop: headTop, inner: true)
        canvas.fillRounded(PixelRect(x: 21, y: headTop + 4, width: 5, height: 3), radius: 1, color: cream)
        canvas.fill(PixelRect(x: 19, y: headTop + 4, width: 2, height: 1), color: eye)
        canvas.fill(PixelRect(x: 20, y: headTop + 5, width: 3, height: 1), color: cream)
        canvas.fill(PixelRect(x: 24, y: headTop + 4, width: 1, height: 1), color: pink)

        // Tail wrapped around the front.
        canvas.drawLine(fromX: 4, fromY: 19, toX: 15, toY: 19, thickness: 2, color: fur)
        canvas.fill(PixelRect(x: 15, y: 19, width: 2, height: 2), color: cream)
    }

    // MARK: - Shared parts

    private static func drawHead(canvas: inout Canvas, pose: CatPose, headX: Int, headTop: Int) {
        drawEar(canvas: &canvas, x: headX + 1, headTop: headTop, inner: false)
        drawEar(canvas: &canvas, x: headX + 7, headTop: headTop, inner: true)

        canvas.fillRounded(
            PixelRect(x: headX, y: headTop, width: 12, height: 10),
            radius: 4,
            color: fur
        )

        // Forehead tabby marks.
        canvas.fill(PixelRect(x: headX + 4, y: headTop + 1, width: 1, height: 2), color: stripe)
        canvas.fill(PixelRect(x: headX + 7, y: headTop + 1, width: 1, height: 2), color: stripe)
        canvas.setPixel(headX + 5, headTop + 1, color: stripe)

        // Cheek fluff and muzzle.
        canvas.blendPixel(headX + 2, headTop + 7, color: furDark, amount: 0.55)
        canvas.fillRounded(
            PixelRect(x: headX + 6, y: headTop + 5, width: 6, height: 4),
            radius: 2,
            color: cream
        )
        canvas.fillRounded(
            PixelRect(x: headX + 10, y: headTop + 5, width: 2, height: 2),
            radius: 1,
            color: cream
        )

        drawEye(canvas: &canvas, eyes: pose.eyes, headX: headX, headTop: headTop)
        canvas.blendPixel(headX + 4, headTop + 7, color: pink, amount: 0.28)

        // Nose, mouth, chin.
        canvas.setPixel(headX + 9, headTop + 5, color: pink)
        canvas.setPixel(headX + 9, headTop + 6, color: mouth)
        canvas.setPixel(headX + 8, headTop + 6, color: mouth)
        canvas.setPixel(headX + 10, headTop + 6, color: mouth)
        canvas.setPixel(headX + 9, headTop + 7, color: cream)
    }

    private static func drawEar(canvas: inout Canvas, x: Int, headTop: Int, inner: Bool) {
        canvas.setPixel(x + 1, headTop - 2, color: fur)
        canvas.fill(PixelRect(x: x, y: headTop - 1, width: 3, height: 1), color: fur)
        if inner {
            canvas.setPixel(x + 1, headTop - 1, color: pink)
        } else {
            canvas.setPixel(x + 1, headTop - 1, color: furDark)
        }
    }

    private static func drawEye(canvas: inout Canvas, eyes: CatPose.Eyes, headX: Int, headTop: Int) {
        let eyeX = headX + 6
        let eyeY = headTop + 2
        switch eyes {
        case .open:
            canvas.fill(PixelRect(x: eyeX, y: eyeY, width: 2, height: 3), color: eye)
            canvas.setPixel(eyeX + 1, eyeY, color: eyeShine)
            canvas.setPixel(eyeX, eyeY + 2, color: iris)
        case .blink:
            canvas.fill(PixelRect(x: eyeX, y: eyeY + 2, width: 2, height: 1), color: eye)
        case .closed:
            canvas.fill(PixelRect(x: eyeX, y: eyeY + 1, width: 3, height: 1), color: eye)
        case .happy:
            canvas.setPixel(eyeX, eyeY + 1, color: eye)
            canvas.setPixel(eyeX + 1, eyeY, color: eye)
            canvas.setPixel(eyeX + 2, eyeY + 1, color: eye)
        }

    }

    private static func drawCollar(canvas: inout Canvas, headX: Int, y: Int) {
        canvas.fill(PixelRect(x: headX + 1, y: y, width: 9, height: 1), color: collar)
        canvas.fill(PixelRect(x: headX + 7, y: y + 1, width: 2, height: 2), color: bell)
        canvas.setPixel(headX + 8, y + 2, color: bellShine)
    }

    private static func drawLeg(canvas: inout Canvas, x: Int, lifted: Bool, far: Bool) {
        let color = far ? furDark : fur
        let bottom = lifted ? baselineRow - 1 : baselineRow
        let top = bottom - 3
        canvas.fillRounded(
            PixelRect(x: x, y: top, width: 3, height: 4),
            radius: 1,
            color: color
        )
        canvas.fill(PixelRect(x: x, y: bottom, width: 3, height: 1), color: cream)
    }

    private static func drawTail(canvas: inout Canvas, pose: CatPose, hipX: Int, hipY: Int) {
        let sway = pose.tailSway
        let startX = Double(hipX)
        let startY = Double(hipY)
        let control1 = (x: startX - 5, y: startY - 1 + sway)
        let control2 = (x: startX - 8 + sway * 2, y: startY - 7)
        let end = (x: startX - 7 + sway * 2.5, y: startY - 10 + sway)

        let steps = 24
        for step in 0...steps {
            let t = Double(step) / Double(steps)
            let point = cubicBezier(
                t: t,
                p0: (startX, startY),
                p1: control1,
                p2: control2,
                p3: end
            )
            let color = step % 8 == 3 ? stripe : fur
            canvas.fill(
                PixelRect(x: Int(point.x.rounded()), y: Int(point.y.rounded()), width: 2, height: 2),
                color: color
            )
        }
        canvas.fill(
            PixelRect(x: Int(end.x.rounded()) - 1, y: Int(end.y.rounded()) - 1, width: 2, height: 2),
            color: cream
        )
    }

    private static func drawCurledTail(canvas: inout Canvas, sway: Double) {
        let points = [
            (x: 11.0, y: 18.0),
            (x: 6.0, y: 19.5 + sway * 0.4),
            (x: 4.0, y: 20.0),
            (x: 9.0, y: 20.0),
            (x: 15.0, y: 19.0),
        ]
        for point in points {
            canvas.fill(
                PixelRect(x: Int(point.x.rounded()), y: Int(point.y.rounded()), width: 2, height: 2),
                color: fur
            )
        }
        canvas.fill(PixelRect(x: 15, y: 19, width: 2, height: 1), color: cream)
    }

    /// Whiskers sit outside the silhouette, so they are added after the
    /// outline pass and stay a single crisp pixel wide.
    private static func drawWhiskers(canvas: inout Canvas, headX: Int, headTop: Int) {
        let y = headTop + 6
        canvas.drawLine(fromX: headX + 12, fromY: y - 1, toX: headX + 14, toY: y - 2, thickness: 1, color: whisker)
        canvas.drawLine(fromX: headX + 12, fromY: y + 1, toX: headX + 14, toY: y + 2, thickness: 1, color: whisker)
    }

    private static func cubicBezier(
        t: Double,
        p0: (x: Double, y: Double),
        p1: (x: Double, y: Double),
        p2: (x: Double, y: Double),
        p3: (x: Double, y: Double)
    ) -> (x: Double, y: Double) {
        let mt = 1 - t
        let a = mt * mt * mt
        let b = 3 * mt * mt * t
        let c = 3 * mt * t * t
        let d = t * t * t
        return (
            a * p0.x + b * p1.x + c * p2.x + d * p3.x,
            a * p0.y + b * p1.y + c * p2.y + d * p3.y
        )
    }

    // MARK: - Palette

    private static let fur = RGB(hex: 0xE9944F)
    private static let furDark = RGB(hex: 0xC9762F)
    private static let stripe = RGB(hex: 0xB8611F)
    private static let cream = RGB(hex: 0xF6E0BD)
    private static let outline = RGB(hex: 0x2A1A12)
    private static let eye = RGB(hex: 0x243047)
    private static let iris = RGB(hex: 0x8EB56A)
    private static let eyeShine = RGB(hex: 0xFFFFFF)
    private static let pink = RGB(hex: 0xE2798B)
    private static let mouth = RGB(hex: 0x6B3A32)
    private static let whisker = RGB(hex: 0x4A2A20)
    private static let collar = RGB(hex: 0xB5373F)
    private static let bell = RGB(hex: 0xF2C14E)
    private static let bellShine = RGB(hex: 0xFFE9A8)
}
