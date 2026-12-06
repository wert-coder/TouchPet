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

/// A ginger tabby drawn procedurally into a 28×20 transparent canvas, then
/// outlined. Keeping the cat as code (rather than a sprite sheet) makes new
/// poses cheap and keeps the repository asset-free.
public enum CatSprite {
    public static let width = 28
    public static let height = 20
    /// The row that touches the ground when standing or sitting.
    public static let baselineRow = 19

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
        return canvas
    }

    // MARK: - Poses

    private static func drawStanding(_ canvas: inout Canvas, pose: CatPose) {
        // A lifted paw keeps the planted one on the baseline.
        let frontLifted = pose.moving && pose.walkPhase >= 0.5
        let backLifted = pose.moving && pose.walkPhase < 0.5

        drawTail(canvas: &canvas, pose: pose, hipX: 10, hipY: 14, sitting: false)

        canvas.fillRounded(
            PixelRect(x: 11, y: 16, width: 3, height: backLifted ? 3 : 4),
            radius: 1,
            color: furDark
        )

        canvas.fillRounded(PixelRect(x: 8, y: 8, width: 12, height: 10), radius: 3, color: fur)
        canvas.fill(PixelRect(x: 10, y: 9, width: 1, height: 2), color: stripe)
        canvas.fill(PixelRect(x: 13, y: 8, width: 1, height: 1), color: stripe)
        canvas.fillRounded(PixelRect(x: 16, y: 12, width: 5, height: 4), radius: 2, color: cream)

        canvas.fillRounded(
            PixelRect(x: 17, y: 16, width: 3, height: frontLifted ? 3 : 4),
            radius: 1,
            color: fur
        )
        if !frontLifted, !backLifted {
            canvas.fill(PixelRect(x: 11, y: 19, width: 3, height: 1), color: cream)
            canvas.fill(PixelRect(x: 17, y: 19, width: 3, height: 1), color: cream)
        }

        let headTop = 3
        drawHead(canvas: &canvas, pose: pose, headTop: headTop)

        canvas.fill(PixelRect(x: 15, y: 11, width: 8, height: 1), color: collar)
        canvas.fillRounded(PixelRect(x: 18, y: 12, width: 2, height: 2), radius: 0, color: bell)
    }

    private static func drawSitting(_ canvas: inout Canvas, pose: CatPose) {
        let headTop = 3

        canvas.fillRounded(PixelRect(x: 10, y: 11, width: 10, height: 8), radius: 3, color: fur)
        canvas.fillRounded(PixelRect(x: 9, y: 14, width: 5, height: 5), radius: 2, color: furDark)
        canvas.fillRounded(PixelRect(x: 15, y: 12, width: 5, height: 6), radius: 2, color: cream)
        canvas.fill(PixelRect(x: 16, y: 18, width: 2, height: 1), color: cream)
        canvas.fill(PixelRect(x: 19, y: 18, width: 2, height: 1), color: cream)

        drawHead(canvas: &canvas, pose: pose, headTop: headTop)
        drawCurledTail(canvas: &canvas, sway: pose.tailSway)

        canvas.fill(PixelRect(x: 15, y: 11, width: 8, height: 1), color: collar)
        canvas.fillRounded(PixelRect(x: 18, y: 12, width: 2, height: 2), radius: 0, color: bell)
    }

    private static func drawSleeping(_ canvas: inout Canvas, pose: CatPose) {
        // Curled body.
        canvas.fillRounded(PixelRect(x: 5, y: 13, width: 15, height: 6), radius: 3, color: fur)
        canvas.fillRounded(PixelRect(x: 6, y: 15, width: 4, height: 3), radius: 1, color: furDark)

        // Head resting on the paws.
        let headTop = 11
        canvas.fillRounded(PixelRect(x: 15, y: headTop, width: 10, height: 8), radius: 3, color: fur)
        drawEars(canvas: &canvas, headTop: headTop)
        canvas.fillRounded(PixelRect(x: 20, y: headTop + 3, width: 4, height: 4), radius: 1, color: cream)
        canvas.fill(PixelRect(x: 19, y: headTop + 4, width: 2, height: 1), color: eye)
        canvas.fill(PixelRect(x: 23, y: headTop + 4, width: 1, height: 1), color: pink)

        // Tail wrapped around the front.
        canvas.drawLine(fromX: 5, fromY: 18, toX: 14, toY: 18, thickness: 2, color: fur)
        canvas.fill(PixelRect(x: 15, y: 18, width: 2, height: 2), color: cream)
    }

    // MARK: - Shared parts

    private static func drawHead(canvas: inout Canvas, pose: CatPose, headTop: Int) {
        canvas.fillRounded(PixelRect(x: 14, y: headTop, width: 10, height: 9), radius: 3, color: fur)
        drawEars(canvas: &canvas, headTop: headTop)
        canvas.fillRounded(PixelRect(x: 20, y: headTop + 4, width: 4, height: 4), radius: 1, color: cream)
        canvas.fill(PixelRect(x: 18, y: headTop + 1, width: 2, height: 1), color: stripe)
        drawFace(canvas: &canvas, eyes: pose.eyes, headTop: headTop)
    }

    private static func drawEars(canvas: inout Canvas, headTop: Int) {
        canvas.fill(PixelRect(x: 16, y: headTop - 2, width: 1, height: 1), color: fur)
        canvas.fill(PixelRect(x: 15, y: headTop - 1, width: 2, height: 1), color: fur)
        canvas.fill(PixelRect(x: 16, y: headTop - 1, width: 1, height: 1), color: pink)

        canvas.fill(PixelRect(x: 21, y: headTop - 2, width: 1, height: 1), color: fur)
        canvas.fill(PixelRect(x: 20, y: headTop - 1, width: 2, height: 1), color: fur)
        canvas.fill(PixelRect(x: 20, y: headTop - 1, width: 1, height: 1), color: pink)
    }

    private static func drawFace(canvas: inout Canvas, eyes: CatPose.Eyes, headTop: Int) {
        let eyeY = headTop + 3
        switch eyes {
        case .open:
            canvas.fill(PixelRect(x: 18, y: eyeY, width: 2, height: 2), color: eye)
            canvas.fill(PixelRect(x: 18, y: eyeY, width: 1, height: 1), color: eyeShine)
        case .blink, .closed:
            canvas.fill(PixelRect(x: 18, y: eyeY + 1, width: 2, height: 1), color: eye)
        case .happy:
            canvas.fill(PixelRect(x: 18, y: eyeY + 1, width: 1, height: 1), color: eye)
            canvas.fill(PixelRect(x: 19, y: eyeY, width: 1, height: 1), color: eye)
            canvas.fill(PixelRect(x: 20, y: eyeY + 1, width: 1, height: 1), color: eye)
        }

        canvas.fill(PixelRect(x: 23, y: headTop + 5, width: 1, height: 1), color: pink)
        canvas.fill(PixelRect(x: 22, y: headTop + 6, width: 1, height: 1), color: eye)
    }

    private static func drawTail(canvas: inout Canvas, pose: CatPose, hipX: Int, hipY: Int, sitting: Bool) {
        let sway = pose.tailSway
        let startX = Double(hipX)
        let startY = Double(hipY)
        let control1 = (x: startX - 5, y: startY - 2 + sway)
        let control2 = (x: startX - 7 + sway * 2, y: startY - 6)
        let end = (x: startX - 6 + sway * 2.5, y: startY - 8 + sway)

        let steps = 22
        for step in 0...steps {
            let t = Double(step) / Double(steps)
            let point = cubicBezier(
                t: t,
                p0: (startX, startY),
                p1: control1,
                p2: control2,
                p3: end
            )
            canvas.fill(PixelRect(x: Int(point.x.rounded()), y: Int(point.y.rounded()), width: 2, height: 2), color: fur)
        }
        canvas.fill(
            PixelRect(x: Int(end.x.rounded()) - 1, y: Int(end.y.rounded()) - 1, width: 2, height: 2),
            color: cream
        )
    }

    private static func drawCurledTail(canvas: inout Canvas, sway: Double) {
        let points = [
            (x: 10.0, y: 16.0),
            (x: 5.0, y: 17.5 + sway * 0.5),
            (x: 5.0, y: 19.0),
            (x: 12.0, y: 19.0),
            (x: 18.0, y: 18.0),
        ]
        for point in points {
            canvas.fill(
                PixelRect(x: Int(point.x.rounded()), y: Int(point.y.rounded()), width: 2, height: 2),
                color: fur
            )
        }
        canvas.fill(PixelRect(x: 17, y: 17, width: 2, height: 2), color: cream)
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
    private static let eyeShine = RGB(hex: 0xFFFFFF)
    private static let pink = RGB(hex: 0xE2798B)
    private static let collar = RGB(hex: 0xB5373F)
    private static let bell = RGB(hex: 0xF2C14E)
}
