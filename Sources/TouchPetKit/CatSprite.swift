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

/// A ginger kitten drawn procedurally into a 30×21 transparent canvas, then
/// outlined. The cat faces the viewer: a wide head, tiny body, short legs,
/// round green eyes, and a tail carried high. At Touch Bar scale a friendly
/// face reads better than an anatomically correct profile.
public enum CatSprite {
    public static let width = 30
    public static let height = 21
    /// The row that touches the ground when standing or sitting.
    public static let baselineRow = 20

    public static func render(_ pose: CatPose) -> Canvas {
        var canvas = Canvas(width: width, height: height)
        if pose.sleeping {
            drawSleeping(&canvas)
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
        let phase = pose.moving ? pose.walkPhase.truncatingRemainder(dividingBy: 1) : 0.25
        let liftLeft = pose.moving && phase < 0.3
        let liftRight = pose.moving && (0.55..<0.85).contains(phase)
        // Two little hops per stride, with a one-pixel side-to-side waddle.
        let bobbing = pose.moving && ((0.3..<0.55).contains(phase) || phase >= 0.85)
        let bob = bobbing ? -1 : 0
        let waddle = bobbing ? (phase < 0.55 ? -1 : 1) : 0

        let sway = Int(pose.tailSway.rounded())
        drawTail(
            &canvas,
            points: [
                (20, 17 + bob),
                (23, 16 + bob),
                (25, 14 + bob),
                (26, 12 + bob),
                (25, 10 + bob),
            ],
            sway: sway,
            rings: [2, 7]
        )
        drawBody(&canvas, lean: waddle, liftLeft: liftLeft, liftRight: liftRight)
        drawHead(&canvas, top: 3 + bob, eyes: pose.eyes, lean: waddle)
        drawCollar(&canvas, top: 3 + bob, lean: waddle)
    }

    private static func drawSitting(_ canvas: inout Canvas, pose: CatPose) {
        let sway = Int(pose.tailSway.rounded())

        // Wide haunches and a narrow upright torso make sitting read at a glance.
        canvas.fillEllipse(in: PixelRect(x: 7, y: 16, width: 6, height: 5), color: fur)
        canvas.fillEllipse(in: PixelRect(x: 18, y: 16, width: 6, height: 5), color: fur)
        canvas.fillEllipse(in: PixelRect(x: 11, y: 14, width: 8, height: 7), color: fur)
        canvas.fill(PixelRect(x: 13, y: 14, width: 4, height: 4), color: fur)
        canvas.fillEllipse(in: PixelRect(x: 12, y: 14, width: 6, height: 4), color: cream)

        drawHead(&canvas, top: 4, eyes: pose.eyes, lean: 0)
        drawCollar(&canvas, top: 4, lean: 0)

        // Orange front legs with cream socks, separated by fur-dark seams so
        // they stay distinct from the torso at 1×.
        canvas.fill(PixelRect(x: 13, y: 17, width: 2, height: 3), color: fur)
        canvas.fill(PixelRect(x: 16, y: 17, width: 2, height: 3), color: fur)
        canvas.fill(PixelRect(x: 13, y: 20, width: 2, height: 1), color: cream)
        canvas.fill(PixelRect(x: 16, y: 20, width: 2, height: 1), color: cream)
        canvas.fill(PixelRect(x: 12, y: 17, width: 1, height: 3), color: furDark)
        canvas.fill(PixelRect(x: 15, y: 17, width: 1, height: 3), color: furDark)
        canvas.fill(PixelRect(x: 18, y: 17, width: 1, height: 3), color: furDark)

        drawTail(
            &canvas,
            points: [(21, 19), (24, 19), (26, 17), (26, 15), (24, 14)],
            sway: sway,
            rings: [2, 7]
        )
    }

    private static func drawSleeping(_ canvas: inout Canvas) {
        // Curled loaf: body low on the left, head tucked on the right.
        canvas.fillEllipse(in: PixelRect(x: 4, y: 14, width: 14, height: 7), color: fur)
        canvas.fill(PixelRect(x: 7, y: 14, width: 1, height: 2), color: stripe)
        canvas.fill(PixelRect(x: 10, y: 13, width: 1, height: 2), color: stripe)
        canvas.fill(PixelRect(x: 13, y: 14, width: 1, height: 2), color: stripe)

        // Tail curled up the left side, where it stays visible against the sky.
        canvas.fill(PixelRect(x: 4, y: 17, width: 2, height: 2), color: fur)
        canvas.fill(PixelRect(x: 3, y: 15, width: 2, height: 2), color: fur)
        canvas.setPixel(4, 16, color: stripe)
        canvas.fill(PixelRect(x: 3, y: 14, width: 2, height: 1), color: cream)

        // A shadow along the neck separates the head from the body.
        canvas.fill(PixelRect(x: 18, y: 14, width: 1, height: 5), color: furDark)

        drawSleepingHead(&canvas)
    }

    // MARK: - Shared parts

    private static func drawHead(
        _ canvas: inout Canvas,
        top: Int,
        eyes: CatPose.Eyes,
        lean: Int
    ) {
        let hx = 8 + lean

        // Ears first, so the head covers their base.
        canvas.setPixel(hx + 1, top - 2, color: fur)
        canvas.fill(PixelRect(x: hx, y: top - 1, width: 3, height: 2), color: fur)
        canvas.setPixel(hx + 1, top - 1, color: pink)
        canvas.setPixel(hx + 11, top - 2, color: fur)
        canvas.fill(PixelRect(x: hx + 10, y: top - 1, width: 3, height: 2), color: fur)
        canvas.setPixel(hx + 11, top - 1, color: pink)

        // Rounded head.
        canvas.fill(PixelRect(x: hx + 2, y: top, width: 10, height: 1), color: fur)
        canvas.fill(PixelRect(x: hx, y: top + 1, width: 14, height: 7), color: fur)
        canvas.fill(PixelRect(x: hx + 1, y: top + 8, width: 12, height: 1), color: fur)
        canvas.fill(PixelRect(x: hx + 3, y: top + 9, width: 8, height: 1), color: fur)

        // Cheek shading and tabby forehead marks.
        canvas.setPixel(hx + 1, top + 7, color: furDark)
        canvas.setPixel(hx + 12, top + 7, color: furDark)
        canvas.fill(PixelRect(x: hx + 4, y: top + 1, width: 1, height: 2), color: stripe)
        canvas.fill(PixelRect(x: hx + 6, y: top + 1, width: 1, height: 3), color: stripe)
        canvas.fill(PixelRect(x: hx + 8, y: top + 1, width: 1, height: 2), color: stripe)

        drawEyes(&canvas, eyes: eyes, headX: hx, top: top)

        // Cream muzzle, pink nose, tiny mouth.
        canvas.fillEllipse(in: PixelRect(x: hx + 3, y: top + 5, width: 8, height: 4), color: cream)
        canvas.fill(PixelRect(x: hx + 6, y: top + 6, width: 2, height: 1), color: pink)
        if eyes == .happy {
            canvas.fill(PixelRect(x: hx + 5, y: top + 7, width: 4, height: 1), color: mouth)
            canvas.setPixel(hx + 6, top + 8, color: pink)
            canvas.setPixel(hx + 7, top + 8, color: pink)
        } else {
            canvas.fill(PixelRect(x: hx + 6, y: top + 7, width: 2, height: 1), color: mouth)
        }

        // Blush is what sells "kitten" more than any other pixel.
        canvas.setPixel(hx + 1, top + 6, color: blush)
        canvas.setPixel(hx + 12, top + 6, color: blush)
    }

    private static func drawEyes(
        _ canvas: inout Canvas,
        eyes: CatPose.Eyes,
        headX: Int,
        top: Int
    ) {
        for eyeX in [headX + 2, headX + 9] {
            switch eyes {
            case .open, .happy:
                canvas.fill(PixelRect(x: eyeX, y: top + 2, width: 3, height: 4), color: eye)
                canvas.setPixel(eyeX + 1, top + 2, color: eyeShine)
                canvas.setPixel(eyeX + 1, top + 3, color: iris)
                canvas.setPixel(eyeX + 1, top + 4, color: iris)
                canvas.setPixel(eyeX + 1, top + 5, color: iris)
                if eyes == .happy {
                    canvas.setPixel(eyeX + 2, top + 3, color: eyeShine)
                }
            case .blink:
                canvas.fill(PixelRect(x: eyeX, y: top + 4, width: 3, height: 1), color: eye)
            case .closed:
                canvas.fill(PixelRect(x: eyeX, y: top + 3, width: 2, height: 1), color: eye)
                canvas.setPixel(eyeX + 2, top + 4, color: eye)
            }
        }
    }

    private static func drawSleepingHead(_ canvas: inout Canvas) {
        let hx = 19
        let top = 12

        canvas.setPixel(hx + 1, top - 2, color: fur)
        canvas.fill(PixelRect(x: hx, y: top - 1, width: 3, height: 2), color: fur)
        canvas.setPixel(hx + 1, top - 1, color: pink)
        canvas.setPixel(hx + 7, top - 2, color: fur)
        canvas.fill(PixelRect(x: hx + 6, y: top - 1, width: 3, height: 2), color: fur)
        canvas.setPixel(hx + 7, top - 1, color: pink)

        canvas.fill(PixelRect(x: hx + 2, y: top, width: 6, height: 1), color: fur)
        canvas.fill(PixelRect(x: hx, y: top + 1, width: 10, height: 5), color: fur)
        canvas.fill(PixelRect(x: hx + 1, y: top + 6, width: 8, height: 1), color: fur)
        canvas.fill(PixelRect(x: hx + 3, y: top + 7, width: 4, height: 1), color: fur)

        // Closed eyes and a soft muzzle.
        canvas.fill(PixelRect(x: hx + 1, y: top + 3, width: 2, height: 1), color: eye)
        canvas.fill(PixelRect(x: hx + 5, y: top + 3, width: 2, height: 1), color: eye)
        canvas.fillEllipse(in: PixelRect(x: hx + 2, y: top + 4, width: 5, height: 3), color: cream)
        canvas.fill(PixelRect(x: hx + 4, y: top + 4, width: 2, height: 1), color: pink)
        canvas.setPixel(hx + 4, top + 5, color: mouth)

        // A paw tucked under the chin.
        canvas.fill(PixelRect(x: hx + 6, y: top + 6, width: 3, height: 2), color: cream)
    }

    private static func drawCollar(_ canvas: inout Canvas, top: Int, lean: Int) {
        let hx = 8 + lean
        canvas.fill(PixelRect(x: hx + 2, y: top + 10, width: 10, height: 1), color: collar)
        canvas.fill(PixelRect(x: hx + 6, y: top + 11, width: 2, height: 2), color: bell)
        canvas.setPixel(hx + 6, top + 11, color: bellShine)
    }

    private static func drawBody(
        _ canvas: inout Canvas,
        lean: Int,
        liftLeft: Bool,
        liftRight: Bool
    ) {
        let cx = 15 + lean

        // Pear-shaped torso with a straight top under the head.
        canvas.fillEllipse(in: PixelRect(x: cx - 6, y: 12, width: 12, height: 6), color: fur)
        canvas.fill(PixelRect(x: cx - 4, y: 13, width: 8, height: 4), color: fur)
        canvas.fillEllipse(in: PixelRect(x: cx - 3, y: 14, width: 6, height: 4), color: cream)

        for (x, lifted) in [(11, liftLeft), (16, liftRight)] {
            let foot = lifted ? 19 : 20
            canvas.fill(PixelRect(x: x, y: 17, width: 3, height: foot - 17), color: fur)
            canvas.fill(PixelRect(x: x, y: foot, width: 3, height: 1), color: cream)
        }
    }

    /// Draws a one-pixel tail with a two-pixel base, a cream tip, and a couple
    /// of dark rings. The centre line is walked in small steps so bends stay
    /// connected instead of turning into dotted diagonal segments.
    private static func drawTail(
        _ canvas: inout Canvas,
        points: [(Int, Int)],
        sway: Int,
        rings: [Int]
    ) {
        guard points.count > 1 else { return }

        var path: [(x: Int, y: Int, segment: Int)] = []
        for index in 0..<(points.count - 1) {
            let start = points[index]
            let end = points[index + 1]
            let dx = end.0 - start.0
            let dy = end.1 - start.1
            let steps = max(abs(dx), abs(dy), 1)
            for step in 0..<steps {
                let t = Double(step) / Double(steps)
                let x = start.0 + Int((Double(dx) * t).rounded())
                let y = start.1 + Int((Double(dy) * t).rounded())
                path.append((x: x + (index > 0 ? sway : 0), y: y, segment: index))
            }
        }
        path.append((
            x: points[points.count - 1].0 + sway,
            y: points[points.count - 1].1,
            segment: points.count - 2
        ))

        for point in path {
            canvas.setPixel(point.x, point.y, color: fur)
            if point.segment == 0 {
                canvas.setPixel(point.x + 1, point.y, color: fur)
            }
        }
        for index in rings where index < path.count {
            canvas.setPixel(path[index].x, path[index].y, color: stripe)
        }
        for point in path.suffix(2) {
            canvas.setPixel(point.x, point.y, color: cream)
        }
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
    private static let blush = RGB(hex: 0xE59A70)
    private static let mouth = RGB(hex: 0x6B3A32)
    private static let collar = RGB(hex: 0xB5373F)
    private static let bell = RGB(hex: 0xF2C14E)
    private static let bellShine = RGB(hex: 0xFFE9A8)
}
