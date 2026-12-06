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
    /// `1` just after a direction change, `0` once settled. Drives the
    /// one-pixel crouch that hides the mirror flip.
    public var turn: Double = 0
    /// True at chase speed. Pulls the ears back and lengthens the stride.
    public var running = false
    /// `1` while one ear twitches; `0` at rest.
    public var earFlick: Double = 0
    /// True during the short wake-up yawn.
    public var yawning = false
    /// `1` at the start of a sit, easing to `0` as the cat settles.
    public var settle: Double = 0

    public init() {}
}

/// A ginger kitten drawn procedurally into a 34×21 transparent canvas, then
/// outlined. Standing and walking use a low three-quarter side view: a long
/// body on four paws, an oversized head turned toward the viewer, and a tail
/// carried high. Sitting keeps the front-facing chibi pose that reads best at
/// 30 pt; sleeping is a curled loaf.
public enum CatSprite {
    public static let width = 34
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
        let phase = pose.moving ? pose.walkPhase.truncatingRemainder(dividingBy: 1) : 0
        // Two small body bobs per stride, one over each diagonal pair.
        let bob = pose.moving && sin(phase * .pi * 4) > 0.55 ? -1 : 0
        // Compress the silhouette for a few frames when the cat turns around.
        let squash = pose.turn > 0.3 ? 1 : 0
        let sway = Int((pose.tailSway * 1.8).rounded())

        let tailPoints: [(Int, Int)]
        if pose.running {
            tailPoints = [
                (5 + squash, 13 + bob),
                (2 + squash, 12 + bob),
                (0 + squash, 10 + bob),
                (0 + squash, 8 + bob),
                (2 + squash, 6 + bob),
            ]
        } else {
            tailPoints = [
                (5 + squash, 14 + bob),
                (2 + squash, 14 + bob),
                (0 + squash, 12 + bob),
                (0 + squash, 9 + bob),
                (2 + squash, 7 + bob),
                (4 + squash, 6 + bob),
            ]
        }
        drawTail(&canvas, points: tailPoints, sway: sway, rings: [3, 6, 9])

        drawLegs(
            &canvas,
            phase: phase,
            moving: pose.moving,
            running: pose.running,
            squash: squash
        )
        drawSideBody(&canvas, bob: bob, squash: squash)
        drawSideHead(
            &canvas,
            top: 4 + bob + squash,
            eyes: pose.yawning ? .closed : pose.eyes,
            squash: squash,
            running: pose.running,
            earFlick: pose.earFlick > 0.5,
            yawning: pose.yawning
        )
        drawSideCollar(&canvas, headTop: 4 + bob + squash, squash: squash)
    }

    private static func drawSitting(_ canvas: inout Canvas, pose: CatPose) {
        let sway = Int(pose.tailSway.rounded())

        // Wide haunches and a narrow upright torso: the front-facing sit that
        // reads clearly at 1× and that the first pass got right.
        canvas.fillEllipse(in: PixelRect(x: 7, y: 16, width: 6, height: 5), color: fur)
        canvas.fillEllipse(in: PixelRect(x: 18, y: 16, width: 6, height: 5), color: fur)
        canvas.fillEllipse(in: PixelRect(x: 11, y: 14, width: 8, height: 7), color: fur)
        canvas.fill(PixelRect(x: 13, y: 14, width: 4, height: 4), color: fur)
        canvas.fillEllipse(in: PixelRect(x: 12, y: 14, width: 6, height: 4), color: cream)

        let settle = pose.settle > 0.4 ? 1 : 0
        drawHead(
            &canvas,
            top: 4 + settle,
            eyes: pose.yawning ? .closed : pose.eyes,
            lean: 0,
            earFlick: pose.earFlick > 0.5,
            yawning: pose.yawning
        )
        drawCollar(&canvas, top: 4 + settle, lean: 0)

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
        canvas.fillEllipse(in: PixelRect(x: 6, y: 14, width: 14, height: 7), color: fur)
        canvas.fill(PixelRect(x: 9, y: 14, width: 1, height: 2), color: stripe)
        canvas.fill(PixelRect(x: 12, y: 13, width: 1, height: 2), color: stripe)
        canvas.fill(PixelRect(x: 15, y: 14, width: 1, height: 2), color: stripe)

        // Tail curled up the left side, where it stays visible against the sky.
        canvas.fill(PixelRect(x: 6, y: 17, width: 2, height: 2), color: fur)
        canvas.fill(PixelRect(x: 5, y: 15, width: 2, height: 2), color: fur)
        canvas.setPixel(6, 16, color: stripe)
        canvas.fill(PixelRect(x: 5, y: 14, width: 2, height: 1), color: cream)

        // A shadow along the neck separates the head from the body.
        canvas.fill(PixelRect(x: 20, y: 14, width: 1, height: 5), color: furDark)

        drawSleepingHead(&canvas)
    }

    // MARK: - Side-view standing parts

    private static func drawLegs(
        _ canvas: inout Canvas,
        phase: Double,
        moving: Bool,
        running: Bool,
        squash: Int
    ) {
        // At a wander the cat uses a four-beat lateral walk; at a chase the
        // legs pair diagonally into a trot. Far legs are drawn first and one
        // tone darker so the body keeps its depth at 1×.
        let legs: [(x: Int, phase: Double, far: Bool)]
        if running {
            legs = [
                (5, 0.00, true),
                (15, 0.50, true),
                (10, 0.50, false),
                (20, 0.00, false),
            ]
        } else {
            legs = [
                (5, 0.00, true),
                (15, 0.50, true),
                (10, 0.25, false),
                (20, 0.75, false),
            ]
        }

        for leg in legs {
            let angle = (phase + leg.phase) * 2 * .pi
            let step = moving
                ? Int((cos(angle) * (running ? 2.0 : 1.2)).rounded())
                : 0
            let lift = moving && sin(angle) > 0.6 ? 1 : 0
            let x = leg.x + step + squash
            let foot = baselineRow - lift
            let color = leg.far ? furDark : fur
            let paw = leg.far ? creamDim : cream

            canvas.fill(
                PixelRect(x: x, y: 13, width: 2, height: foot - 13 + 1),
                color: color
            )
            canvas.fill(PixelRect(x: x, y: foot, width: 2, height: 1), color: paw)
        }
    }

    private static func drawSideBody(_ canvas: inout Canvas, bob: Int, squash: Int) {
        let left = 4 + squash
        let width = 18 - squash * 2
        let top = 9 + bob + squash

        canvas.fillEllipse(
            in: PixelRect(x: left, y: top, width: width, height: 8),
            color: fur
        )
        canvas.fill(PixelRect(x: left + 2, y: top + 1, width: width - 4, height: 6), color: fur)
        canvas.fillEllipse(
            in: PixelRect(x: left, y: top + 1, width: 7, height: 7),
            color: fur
        )

        // Cream chest and belly, with a soft shadow under the ribs.
        canvas.fillEllipse(
            in: PixelRect(x: left + width - 6, y: top + 3, width: 6, height: 5),
            color: cream
        )
        canvas.fill(
            PixelRect(x: left + 5, y: top + 6, width: width - 9, height: 2),
            color: cream
        )
        canvas.fill(
            PixelRect(x: left + 4, y: top + 7, width: width - 9, height: 1),
            color: furDark
        )

        for offset in [3, 6, 9] {
            canvas.fill(PixelRect(x: left + offset, y: top, width: 1, height: 2), color: stripe)
        }
        canvas.fill(PixelRect(x: left + width - 1, y: top + 2, width: 1, height: 3), color: furDark)
    }

    private static func drawSideHead(
        _ canvas: inout Canvas,
        top: Int,
        eyes: CatPose.Eyes,
        squash: Int,
        running: Bool,
        earFlick: Bool,
        yawning: Bool
    ) {
        let hx = 19 + squash
        let earLean = running ? -1 : 0
        let flick = earFlick ? 1 : 0

        // Ears first, so the head covers their base. A flick slides the near
        // ear outward by a pixel for two or three frames.
        canvas.setPixel(hx + 2 + earLean, top - 3, color: fur)
        canvas.fill(PixelRect(x: hx + 1, y: top - 2, width: 3, height: 2), color: fur)
        canvas.setPixel(hx + 2, top - 2, color: pink)
        canvas.setPixel(hx + 10 + earLean + flick, top - 3, color: fur)
        canvas.fill(PixelRect(x: hx + 9 + flick, y: top - 2, width: 3, height: 2), color: fur)
        canvas.setPixel(hx + 10 + flick, top - 2, color: pink)

        // Rounded head, a little wider than tall.
        canvas.fill(PixelRect(x: hx + 3, y: top, width: 8, height: 1), color: fur)
        canvas.fill(PixelRect(x: hx + 1, y: top + 1, width: 12, height: 1), color: fur)
        canvas.fill(PixelRect(x: hx, y: top + 2, width: 14, height: 6), color: fur)
        canvas.fill(PixelRect(x: hx + 1, y: top + 8, width: 12, height: 1), color: fur)
        canvas.fill(PixelRect(x: hx + 2, y: top + 9, width: 11, height: 1), color: fur)
        canvas.fill(PixelRect(x: hx + 3, y: top + 10, width: 8, height: 1), color: fur)
        canvas.fill(PixelRect(x: hx + 5, y: top + 11, width: 5, height: 1), color: fur)

        // Tabby forehead and cheek shading.
        canvas.fill(PixelRect(x: hx + 3, y: top + 1, width: 1, height: 2), color: stripe)
        canvas.fill(PixelRect(x: hx + 5, y: top + 1, width: 1, height: 3), color: stripe)
        canvas.fill(PixelRect(x: hx + 7, y: top + 1, width: 1, height: 2), color: stripe)
        canvas.setPixel(hx, top + 7, color: furDark)
        canvas.setPixel(hx + 13, top + 7, color: furDark)

        // Cream muzzle, then the eyes so the muzzle never covers them.
        canvas.fillEllipse(
            in: PixelRect(x: hx + 4, y: top + 6, width: 9, height: 4),
            color: cream
        )
        canvas.fill(PixelRect(x: hx + 6, y: top + 9, width: 5, height: 1), color: cream)

        drawSideEyes(&canvas, eyes: eyes, headX: hx, top: top)

        // Pink nose, tiny mouth, open smile when petted, wide yawn on waking.
        canvas.fill(PixelRect(x: hx + 8, y: top + 6, width: 2, height: 1), color: pink)
        if yawning {
            canvas.fill(PixelRect(x: hx + 7, y: top + 7, width: 4, height: 2), color: mouth)
            canvas.fill(PixelRect(x: hx + 8, y: top + 8, width: 2, height: 1), color: pink)
        } else if eyes == .happy {
            canvas.fill(PixelRect(x: hx + 7, y: top + 7, width: 4, height: 1), color: mouth)
            canvas.fill(PixelRect(x: hx + 8, y: top + 8, width: 2, height: 1), color: pink)
        } else {
            canvas.fill(PixelRect(x: hx + 8, y: top + 7, width: 2, height: 1), color: mouth)
        }

        // Blush is what sells "kitten" more than any other pixel.
        canvas.setPixel(hx + 2, top + 7, color: blush)
        canvas.setPixel(hx + 12, top + 7, color: blush)
    }

    private static func drawSideEyes(
        _ canvas: inout Canvas,
        eyes: CatPose.Eyes,
        headX: Int,
        top: Int
    ) {
        let farEyeX = headX + 3
        let nearEyeX = headX + 7

        switch eyes {
        case .open, .happy:
            canvas.fill(PixelRect(x: farEyeX, y: top + 3, width: 2, height: 3), color: eye)
            canvas.setPixel(farEyeX, top + 4, color: iris)

            canvas.fill(PixelRect(x: nearEyeX, y: top + 3, width: 3, height: 4), color: eye)
            canvas.setPixel(nearEyeX + 1, top + 3, color: eyeShine)
            canvas.setPixel(nearEyeX + 1, top + 4, color: iris)
            canvas.setPixel(nearEyeX + 1, top + 5, color: iris)
            canvas.setPixel(nearEyeX + 1, top + 6, color: iris)
            if eyes == .happy {
                canvas.setPixel(nearEyeX + 2, top + 4, color: eyeShine)
            }
        case .blink:
            canvas.fill(PixelRect(x: farEyeX, y: top + 4, width: 2, height: 1), color: eye)
            canvas.fill(PixelRect(x: nearEyeX, y: top + 4, width: 3, height: 1), color: eye)
        case .closed:
            canvas.fill(PixelRect(x: farEyeX, y: top + 4, width: 2, height: 1), color: eye)
            canvas.fill(PixelRect(x: nearEyeX, y: top + 4, width: 3, height: 1), color: eye)
            canvas.setPixel(nearEyeX + 2, top + 5, color: eye)
        }
    }

    private static func drawSideCollar(
        _ canvas: inout Canvas,
        headTop: Int,
        squash: Int
    ) {
        let hx = 19 + squash
        let y = headTop + 11
        canvas.fill(PixelRect(x: hx + 1, y: y, width: 7, height: 1), color: collar)
        canvas.fill(PixelRect(x: hx + 4, y: y + 1, width: 2, height: 2), color: bell)
        canvas.setPixel(hx + 4, y + 1, color: bellShine)
        canvas.setPixel(hx + 1, y + 1, color: collarDark)
    }

    // MARK: - Front-facing sitting parts

    private static func drawHead(
        _ canvas: inout Canvas,
        top: Int,
        eyes: CatPose.Eyes,
        lean: Int,
        earFlick: Bool,
        yawning: Bool
    ) {
        let hx = 8 + lean
        let flick = earFlick ? 1 : 0

        // Ears first, so the head covers their base.
        canvas.setPixel(hx + 1, top - 2, color: fur)
        canvas.fill(PixelRect(x: hx, y: top - 1, width: 3, height: 2), color: fur)
        canvas.setPixel(hx + 1, top - 1, color: pink)
        canvas.setPixel(hx + 11 + flick, top - 2, color: fur)
        canvas.fill(PixelRect(x: hx + 10 + flick, y: top - 1, width: 3, height: 2), color: fur)
        canvas.setPixel(hx + 11 + flick, top - 1, color: pink)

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

        // Cream muzzle, pink nose, tiny mouth or a wide waking yawn.
        canvas.fillEllipse(in: PixelRect(x: hx + 3, y: top + 5, width: 8, height: 4), color: cream)
        canvas.fill(PixelRect(x: hx + 6, y: top + 6, width: 2, height: 1), color: pink)
        if yawning {
            canvas.fill(PixelRect(x: hx + 5, y: top + 7, width: 4, height: 2), color: mouth)
            canvas.fill(PixelRect(x: hx + 6, y: top + 8, width: 2, height: 1), color: pink)
        } else if eyes == .happy {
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
        let hx = 21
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
    private static let creamDim = RGB(hex: 0xD9BF98)
    private static let outline = RGB(hex: 0x2A1A12)
    private static let eye = RGB(hex: 0x243047)
    private static let iris = RGB(hex: 0x8EB56A)
    private static let eyeShine = RGB(hex: 0xFFFFFF)
    private static let pink = RGB(hex: 0xE2798B)
    private static let blush = RGB(hex: 0xE59A70)
    private static let mouth = RGB(hex: 0x6B3A32)
    private static let collar = RGB(hex: 0xB5373F)
    private static let collarDark = RGB(hex: 0x8E2A31)
    private static let bell = RGB(hex: 0xF2C14E)
    private static let bellShine = RGB(hex: 0xFFE9A8)
}
