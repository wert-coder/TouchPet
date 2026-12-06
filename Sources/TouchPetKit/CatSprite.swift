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
/// body on four paws, a round head turned toward the viewer, and a tail carried
/// high. Sitting keeps the front-facing chibi pose that reads best at 30 pt;
/// sleeping is a curled loaf with the head resting on a paw.
public enum CatSprite {
    /// Body hooks shared by every companion. Colour and accessories live in
    /// `PetCharacter`; the rig only branches on silhouette.
    public enum Morphology: Equatable, Sendable {
        case cat
        case sleek
        case fluffy
        case dog
    }

    public static let width = 34
    public static let height = 21
    /// The row that touches the ground when standing or sitting.
    public static let baselineRow = 20

    public static func render(
        _ pose: CatPose,
        morphology: Morphology = .cat
    ) -> Canvas {
        var canvas = Canvas(width: width, height: height)
        if pose.sleeping {
            drawSleeping(&canvas, pose: pose, morphology: morphology)
        } else if pose.sitting {
            drawSitting(&canvas, pose: pose, morphology: morphology)
        } else {
            drawStanding(&canvas, pose: pose, morphology: morphology)
        }
        canvas.outline(color: outline)
        return canvas
    }

    // MARK: - Poses

    private static func drawStanding(
        _ canvas: inout Canvas,
        pose: CatPose,
        morphology: Morphology
    ) {
        let phase = pose.moving ? pose.walkPhase.truncatingRemainder(dividingBy: 1) : 0
        // Two small lifts per stride, one over each diagonal push-off.
        let gait = pose.moving ? sin(phase * .pi * 4) : 0
        let bob = gait > 0.45 ? -1 : 0
        // The head follows the body a beat later so the walk does not look
        // like one rigid sprite sliding across the bar.
        let headBob = pose.moving && sin((phase - 0.06) * .pi * 4) > 0.45 ? -1 : 0
        // Compress the silhouette for a few frames when the cat turns around.
        let squash = pose.turn > 0.3 ? 1 : 0
        let sway = Int((pose.tailSway * 1.6).rounded())

        let tailPoints: [(Int, Int)]
        if morphology == .dog {
            // A Shiba curl: the tail loops back over the haunch instead of
            // standing straight up.
            tailPoints = [
                (7 + squash, 12 + bob),
                (4 + squash, 12 + bob),
                (3 + squash, 10 + bob),
                (4 + squash, 8 + bob),
                (6 + squash, 8 + bob),
                (7 + squash, 10 + bob),
            ]
        } else if pose.running {
            tailPoints = [
                (7 + squash, 11 + bob),
                (4 + squash, 10 + bob),
                (2 + squash, 8 + bob),
                (2 + squash, 6 + bob),
                (4 + squash, 5 + bob),
            ]
        } else {
            tailPoints = [
                (7 + squash, 11 + bob),
                (4 + squash, 11 + bob),
                (2 + squash, 9 + bob),
                (2 + squash, 6 + bob),
                (4 + squash, 4 + bob),
                (6 + squash, 3 + bob),
            ]
        }
        drawTail(
            &canvas,
            points: tailPoints,
            sway: sway,
            rings: morphology == .dog ? [2, 4] : [3, 7, 10],
            thick: morphology == .fluffy
        )

        // Far legs first, one tone darker so the body keeps its depth at 1×.
        drawLeg(
            &canvas,
            x: 6 + squash,
            phase: phase + 0.00,
            moving: pose.moving,
            running: pose.running,
            far: true,
            bob: bob,
            squash: squash,
            morphology: morphology
        )
        drawLeg(
            &canvas,
            x: 18 + squash,
            phase: phase + 0.50,
            moving: pose.moving,
            running: pose.running,
            far: true,
            bob: bob,
            squash: squash,
            morphology: morphology
        )

        drawSideBody(&canvas, bob: bob, squash: squash, morphology: morphology)

        // Near legs sit in front of the belly, but start below the cream so
        // they never draw over it.
        drawLeg(
            &canvas,
            x: 11 + squash,
            phase: phase + 0.25,
            moving: pose.moving,
            running: pose.running,
            far: false,
            bob: bob,
            squash: squash,
            morphology: morphology
        )
        drawLeg(
            &canvas,
            x: 22 + squash,
            phase: phase + 0.75,
            moving: pose.moving,
            running: pose.running,
            far: false,
            bob: bob,
            squash: squash,
            morphology: morphology
        )

        drawSideCollar(
            &canvas,
            headTop: 3 + bob + headBob + squash,
            squash: squash
        )
        drawSideHead(
            &canvas,
            top: 3 + bob + headBob + squash,
            eyes: pose.yawning ? .closed : pose.eyes,
            squash: squash,
            running: pose.running,
            earFlick: pose.earFlick > 0.5,
            yawning: pose.yawning,
            morphology: morphology
        )
    }

    private static func drawSitting(
        _ canvas: inout Canvas,
        pose: CatPose,
        morphology: Morphology
    ) {
        let sway = Int(pose.tailSway.rounded())
        let settle = pose.settle > 0.4 ? 1 : 0

        // Narrow pear-shaped body: a single smooth base instead of two
        // haunch balls. The front legs read through seams and cream socks.
        let bodyTop = 10 + settle
        let spans: [(left: Int, right: Int)] = [
            (13, 20), (12, 21), (12, 21), (11, 22), (10, 23),
            (10, 23), (9, 24), (9, 24), (10, 23),
        ]
        for (index, span) in spans.enumerated() {
            canvas.fill(
                PixelRect(x: span.left, y: bodyTop + index, width: span.right - span.left + 1, height: 1),
                color: fur
            )
        }
        canvas.fill(PixelRect(x: 13, y: 10 + settle, width: 7, height: 2), color: fur)

        // Cream bib and belly, kept narrow so the torso stays cat-shaped.
        canvas.fillEllipse(
            in: PixelRect(x: 14, y: 11 + settle, width: 6, height: 5),
            color: cream
        )
        canvas.fill(PixelRect(x: 15, y: 15 + settle, width: 4, height: 2), color: cream)

        // Shoulder seams and a soft chest shadow.
        canvas.setPixel(12, 15 + settle, color: furDark)
        canvas.setPixel(21, 15 + settle, color: furDark)
        canvas.setPixel(13, 16, color: furDark)
        canvas.setPixel(20, 16, color: furDark)

        // Front legs, close together with a one-pixel gap.
        canvas.fill(PixelRect(x: 14, y: 17, width: 2, height: 3), color: fur)
        canvas.fill(PixelRect(x: 18, y: 17, width: 2, height: 3), color: fur)
        canvas.fill(PixelRect(x: 14, y: 20, width: 2, height: 1), color: cream)
        canvas.fill(PixelRect(x: 18, y: 20, width: 2, height: 1), color: cream)
        canvas.fill(PixelRect(x: 13, y: 17, width: 1, height: 3), color: furDark)
        canvas.fill(PixelRect(x: 16, y: 17, width: 1, height: 3), color: furDark)
        canvas.fill(PixelRect(x: 20, y: 17, width: 1, height: 3), color: furDark)

        drawHead(
            &canvas,
            top: 2 + settle,
            eyes: pose.yawning ? .closed : pose.eyes,
            lean: 0,
            earFlick: pose.earFlick > 0.5,
            yawning: pose.yawning,
            morphology: morphology
        )
        drawCollar(&canvas, top: 2 + settle, lean: 0)

        // Tail curled around the right hip and resting on the ground.
        let sittingTail: [(Int, Int)] = morphology == .dog
            ? [(23, 18), (26, 18), (27, 16), (27, 14), (25, 13), (23, 14)]
            : [(23, 18), (26, 18), (27, 16), (26, 14), (24, 14)]
        drawTail(
            &canvas,
            points: sittingTail,
            sway: sway,
            rings: morphology == .dog ? [1, 4] : [2, 5],
            thick: morphology == .fluffy
        )
    }

    private static func drawSleeping(
        _ canvas: inout Canvas,
        pose: CatPose,
        morphology: Morphology
    ) {
        let chunky = morphology == .dog || morphology == .fluffy ? 1 : 0
        let sway = Int((pose.tailSway * 0.9).rounded())

        // A curled croissant: high rump on the left, a dipped back, and a low
        // shoulder that flows into the head. The body sits on the baseline so
        // the cat never looks like it is floating.
        canvas.fillEllipse(
            in: PixelRect(x: 4 - chunky, y: 11, width: 14 + chunky * 2, height: 9),
            color: fur
        )
        canvas.fillEllipse(
            in: PixelRect(x: 8, y: 12, width: 14, height: 8),
            color: fur
        )
        canvas.fillEllipse(
            in: PixelRect(x: 12, y: 14, width: 10, height: 6),
            color: fur
        )

        // Back stripes follow the curve of the rump.
        canvas.fill(PixelRect(x: 7, y: 12, width: 1, height: 3), color: stripe)
        canvas.fill(PixelRect(x: 10, y: 11, width: 1, height: 3), color: stripe)
        canvas.fill(PixelRect(x: 13, y: 13, width: 1, height: 2), color: stripe)
        canvas.fill(PixelRect(x: 5, y: 17, width: 1, height: 2), color: furDark)

        // The tail loops over the rump and comes to rest against the head.
        // Drawing it after the body keeps the whole curl readable instead of
        // hiding it behind the flank.
        let tail: [(Int, Int)] = [
            (6, 17),
            (4 + sway, 15),
            (4 + sway, 12),
            (5 + sway, 10),
            (7 + sway, 8),
            (10 + sway, 7),
            (13 + sway, 8),
            (15 + sway, 10),
            (16 + sway, 12),
            (16 + sway, 14),
        ]
        drawSleepingTail(&canvas, points: tail, thick: morphology == .fluffy)

        // A rear paw peeks out under the rump.
        canvas.fill(PixelRect(x: 6, y: baselineRow, width: 4, height: 1), color: creamDim)
        canvas.setPixel(8, baselineRow, color: cream)

        drawSleepingHead(&canvas, morphology: morphology)

        // A soft seam where the head meets the shoulder keeps them from
        // merging into one orange blob.
        canvas.fill(PixelRect(x: 18, y: 15, width: 1, height: 4), color: furDark)
    }

    private static func drawSleepingTail(
        _ canvas: inout Canvas,
        points: [(Int, Int)],
        thick: Bool
    ) {
        var path: [(x: Int, y: Int, segment: Int)] = []
        for index in 0..<(points.count - 1) {
            let start = points[index]
            let end = points[index + 1]
            let dx = end.0 - start.0
            let dy = end.1 - start.1
            let steps = max(abs(dx), abs(dy), 1)
            for step in 0..<steps {
                let t = Double(step) / Double(steps)
                path.append((
                    x: start.0 + Int((Double(dx) * t).rounded()),
                    y: start.1 + Int((Double(dy) * t).rounded()),
                    segment: index
                ))
            }
        }
        path.append((x: points[points.count - 1].0, y: points[points.count - 1].1, segment: points.count - 2))

        for point in path {
            canvas.setPixel(point.x, point.y, color: fur)
            canvas.setPixel(point.x, point.y + 1, color: furDark)
            if thick || point.segment == 0 {
                canvas.setPixel(point.x + 1, point.y, color: fur)
                canvas.setPixel(point.x + 1, point.y + 1, color: furDark)
            }
        }
        for index in [3, 7] where index < path.count {
            canvas.setPixel(path[index].x, path[index].y, color: stripe)
        }
        for point in path.suffix(2) {
            canvas.setPixel(point.x, point.y, color: cream)
        }
    }

    // MARK: - Side-view standing parts

    /// One jointed leg. Hind legs carry a haunch that merges into the rump;
    /// front legs stay slim. The lower leg is two pixels wide on the near side
    /// so it reads as a limb instead of a table leg, and every paw lands on a
    /// cream sock that makes the footfall obvious at 1×.
    private static func drawLeg(
        _ canvas: inout Canvas,
        x: Int,
        phase: Double,
        moving: Bool,
        running: Bool,
        far: Bool,
        bob: Int,
        squash: Int,
        morphology: Morphology
    ) {
        let angle = phase * 2 * .pi
        let stride = running ? 3.6 : 2.6
        let swing = moving ? Int((cos(angle) * stride).rounded()) : 0
        let lift = moving && sin(angle) > 0.05 ? (running ? 2 : 1) : 0
        let hipX = x + squash
        let hipY = 13 + bob
        // At rest the hind hock kicks back and the front elbow pushes forward,
        // so even a still cat has jointed legs rather than four straight posts.
        let restBend = moving ? 0 : (x < 15 ? -1 : 1)
        let kneeX = hipX + restBend + Int((Double(swing) * 0.55).rounded())
        let kneeY = 17 - (lift > 0 ? 1 : 0)
        let footX = hipX + swing
        let footY = baselineRow - lift
        let legColor = far ? furDark : fur
        let pawColor = far ? creamDim : cream

        // The near hind leg gets a rounded haunch under the rump. Front legs
        // stay lean, which keeps the chest from looking like it has columns.
        if !far {
            if x < 15 {
                canvas.fillEllipse(
                    in: PixelRect(x: hipX - 2, y: hipY - 2, width: 5, height: 5),
                    color: fur
                )
            } else {
                canvas.fillEllipse(
                    in: PixelRect(x: hipX - 1, y: hipY - 1, width: 3, height: 3),
                    color: fur
                )
            }
        }

        canvas.drawLine(
            fromX: hipX,
            fromY: hipY,
            toX: kneeX,
            toY: kneeY,
            thickness: far ? 1 : 2,
            color: legColor
        )
        canvas.drawLine(
            fromX: kneeX,
            fromY: kneeY,
            toX: footX,
            toY: footY,
            thickness: far ? 1 : 2,
            color: legColor
        )

        if far {
            canvas.fill(PixelRect(x: footX, y: footY, width: 2, height: 1), color: pawColor)
        } else {
            canvas.fill(PixelRect(x: footX, y: footY, width: 3, height: 1), color: pawColor)
            canvas.setPixel(footX + 2, footY, color: creamDim)
            if morphology == .dog {
                canvas.setPixel(footX + 1, footY - 1, color: pawColor)
            }
        }
    }

    private static func drawSideBody(
        _ canvas: inout Canvas,
        bob: Int,
        squash: Int,
        morphology: Morphology
    ) {
        let left = 5 + squash
        let chunky = morphology == .dog || morphology == .fluffy
        let sleek = morphology == .sleek
        let top = 8 + bob + squash
        let rumpWidth = chunky ? 13 : 12
        let ribWidth = chunky ? 14 : 13

        // Rump, ribcage, and chest overlap into one arched back.
        canvas.fillEllipse(
            in: PixelRect(x: left, y: top + 1, width: rumpWidth, height: chunky ? 8 : 7),
            color: fur
        )
        canvas.fillEllipse(
            in: PixelRect(x: left + 5, y: top, width: ribWidth, height: chunky ? 8 : 7),
            color: fur
        )
        canvas.fillEllipse(
            in: PixelRect(x: left + 13, y: top + 1, width: sleek ? 6 : 7, height: 7),
            color: fur
        )
        canvas.fill(PixelRect(x: left + 3, y: top + 1, width: 14, height: 4), color: fur)

        // A small cream belly patch. No chest bib in side view: the cream
        // muzzle already sits close to the chest, and a bib made the two
        // creams merge into a beard.
        canvas.fillEllipse(
            in: PixelRect(x: left + 6, y: top + 6, width: 6, height: 2),
            color: cream
        )
        canvas.fill(PixelRect(x: left + 5, y: top + 7, width: 9, height: 1), color: furDark)
        canvas.fill(PixelRect(x: left + 16, y: top + 5, width: 1, height: 3), color: furDark)

        // Tabby stripes over the back and haunch.
        for offset in [2, 5, 8, 11] {
            canvas.fill(PixelRect(x: left + offset, y: top + 1, width: 1, height: 2), color: stripe)
        }
        canvas.fill(PixelRect(x: left, y: top + 4, width: 1, height: 2), color: furDark)

        if morphology == .fluffy {
            canvas.setPixel(left - 1, top + 4, color: fur)
            canvas.setPixel(left + 18, top + 4, color: fur)
            canvas.setPixel(left + 17, top + 7, color: fur)
        }
    }

    private static func drawSideHead(
        _ canvas: inout Canvas,
        top: Int,
        eyes: CatPose.Eyes,
        squash: Int,
        running: Bool,
        earFlick: Bool,
        yawning: Bool,
        morphology: Morphology
    ) {
        let hx = 20 + squash
        let earLean = running ? -1 : 0
        let flick = earFlick ? 1 : 0
        let tallEar = morphology == .dog
        let earTop = tallEar ? top - 3 : top - 2
        let earBaseY = tallEar ? top - 2 : top - 1
        let earBaseHeight = tallEar ? 3 : 2

        // Ears first, so the head covers their base. A flick slides the near
        // ear outward by a pixel for two or three frames.
        canvas.setPixel(hx + 2 + earLean, earTop, color: fur)
        canvas.fill(PixelRect(x: hx + 1, y: earBaseY, width: 3, height: earBaseHeight), color: fur)
        canvas.setPixel(hx + 2, earBaseY, color: pink)
        canvas.setPixel(hx + 9 + earLean + flick, earTop, color: fur)
        canvas.fill(PixelRect(x: hx + 8 + flick, y: earBaseY, width: 3, height: earBaseHeight), color: fur)
        canvas.setPixel(hx + 9 + flick, earBaseY, color: pink)

        // Rounded head, a little wider than tall. The chin stops above the
        // collar instead of running down into the chest.
        canvas.fill(PixelRect(x: hx + 3, y: top, width: 7, height: 1), color: fur)
        canvas.fill(PixelRect(x: hx + 1, y: top + 1, width: 11, height: 1), color: fur)
        canvas.fill(PixelRect(x: hx, y: top + 2, width: 13, height: 6), color: fur)
        canvas.fill(PixelRect(x: hx + 1, y: top + 8, width: 11, height: 1), color: fur)
        canvas.fill(PixelRect(x: hx + 3, y: top + 9, width: 7, height: 1), color: fur)
        canvas.fill(PixelRect(x: hx + 5, y: top + 10, width: 3, height: 1), color: fur)
        if morphology == .fluffy {
            canvas.setPixel(hx - 1, top + 7, color: fur)
            canvas.setPixel(hx + 13, top + 7, color: fur)
            canvas.setPixel(hx + 1, top + 9, color: cream)
        }

        // Tabby forehead and cheek shading.
        canvas.fill(PixelRect(x: hx + 3, y: top + 1, width: 1, height: 2), color: stripe)
        canvas.fill(PixelRect(x: hx + 6, y: top + 1, width: 1, height: 2), color: stripe)
        canvas.fill(PixelRect(x: hx + 9, y: top + 1, width: 1, height: 2), color: stripe)
        canvas.setPixel(hx, top + 7, color: furDark)
        canvas.setPixel(hx + 12, top + 7, color: furDark)

        // Cream muzzle, then the eyes so the muzzle never covers them. The
        // muzzle stops one row above the chin so it cannot run into the chest.
        let muzzleWidth = morphology == .dog ? 5 : 6
        canvas.fillEllipse(
            in: PixelRect(x: hx + 4, y: top + 7, width: muzzleWidth, height: 2),
            color: cream
        )
        canvas.setPixel(hx + 3, top + 8, color: creamDim)
        canvas.setPixel(hx + 10, top + 8, color: creamDim)

        drawSideEyes(&canvas, eyes: eyes, headX: hx, top: top)

        // Pink nose, tiny mouth, open smile when petted, wide yawn on waking.
        canvas.fill(PixelRect(x: hx + 6, y: top + 7, width: 2, height: 1), color: pink)
        if yawning {
            canvas.fill(PixelRect(x: hx + 5, y: top + 8, width: 4, height: 1), color: mouth)
            canvas.setPixel(hx + 5, top + 9, color: mouth)
            canvas.setPixel(hx + 6, top + 9, color: pink)
            canvas.setPixel(hx + 7, top + 9, color: pink)
            canvas.setPixel(hx + 8, top + 9, color: mouth)
        } else if eyes == .happy {
            canvas.fill(PixelRect(x: hx + 5, y: top + 8, width: 4, height: 1), color: mouth)
            canvas.setPixel(hx + 6, top + 9, color: pink)
            canvas.setPixel(hx + 7, top + 9, color: pink)
        } else {
            canvas.fill(PixelRect(x: hx + 6, y: top + 8, width: 2, height: 1), color: mouth)
            canvas.setPixel(hx + 5, top + 8, color: creamDim)
            canvas.setPixel(hx + 8, top + 8, color: creamDim)
        }

        // Blush is what sells "kitten" more than any other pixel.
        canvas.setPixel(hx + 2, top + 7, color: blush)
        canvas.setPixel(hx + 11, top + 7, color: blush)
    }

    private static func drawSideEyes(
        _ canvas: inout Canvas,
        eyes: CatPose.Eyes,
        headX: Int,
        top: Int
    ) {
        let farEyeX = headX + 2
        let nearEyeX = headX + 8

        switch eyes {
        case .open, .happy:
            // 3×2 eyes with one lit pixel. A larger eye reads as a kitten, but
            // keeping it only two rows tall avoids the old black-bar stare.
            canvas.fill(PixelRect(x: farEyeX, y: top + 3, width: 3, height: 1), color: eye)
            canvas.setPixel(farEyeX + 1, top + 3, color: furDark)
            canvas.fill(PixelRect(x: farEyeX, y: top + 4, width: 3, height: 1), color: eye)
            canvas.setPixel(farEyeX + 1, top + 4, color: iris)

            canvas.fill(PixelRect(x: nearEyeX, y: top + 3, width: 3, height: 1), color: eye)
            canvas.setPixel(nearEyeX + 1, top + 3, color: eyeShine)
            canvas.fill(PixelRect(x: nearEyeX, y: top + 4, width: 3, height: 1), color: eye)
            canvas.setPixel(nearEyeX + 1, top + 4, color: iris)
            if eyes == .happy {
                canvas.setPixel(nearEyeX + 2, top + 3, color: eyeShine)
            }
        case .blink:
            canvas.fill(PixelRect(x: farEyeX, y: top + 4, width: 3, height: 1), color: eye)
            canvas.fill(PixelRect(x: nearEyeX, y: top + 4, width: 3, height: 1), color: eye)
        case .closed:
            canvas.fill(PixelRect(x: farEyeX, y: top + 4, width: 3, height: 1), color: eye)
            canvas.fill(PixelRect(x: nearEyeX, y: top + 4, width: 3, height: 1), color: eye)
            canvas.setPixel(farEyeX, top + 5, color: eye)
            canvas.setPixel(nearEyeX + 2, top + 5, color: eye)
        }
    }

    private static func drawSideCollar(
        _ canvas: inout Canvas,
        headTop: Int,
        squash: Int
    ) {
        let hx = 20 + squash
        // The collar wraps around the neck and disappears under the chin in
        // this three-quarter view. Drawing it before the head lets the chin
        // cover the far side, so it reads as a band instead of a red shelf.
        let y = headTop + 10
        canvas.fill(PixelRect(x: hx + 2, y: y, width: 4, height: 1), color: collar)
        canvas.fill(PixelRect(x: hx + 3, y: y + 1, width: 4, height: 1), color: collar)
        canvas.setPixel(hx + 2, y + 1, color: collarDark)
        canvas.setPixel(hx + 3, y + 2, color: collarDark)
        canvas.fill(PixelRect(x: hx + 4, y: y + 2, width: 2, height: 2), color: bell)
        canvas.setPixel(hx + 4, y + 2, color: bellShine)
    }

    // MARK: - Front-facing sitting parts

    private static func drawHead(
        _ canvas: inout Canvas,
        top: Int,
        eyes: CatPose.Eyes,
        lean: Int,
        earFlick: Bool,
        yawning: Bool,
        morphology: Morphology
    ) {
        let hx = 11 + lean
        let flick = earFlick ? 1 : 0
        let tallEar = morphology == .dog
        let earTop = tallEar ? top - 3 : top - 2
        let earBaseY = tallEar ? top - 2 : top - 1
        let earBaseHeight = tallEar ? 3 : 2

        // Ears first, so the head covers their base.
        canvas.setPixel(hx + 1, earTop, color: fur)
        canvas.fill(PixelRect(x: hx, y: earBaseY, width: 3, height: earBaseHeight), color: fur)
        canvas.setPixel(hx + 1, earBaseY, color: pink)
        canvas.setPixel(hx + 11 + flick, earTop, color: fur)
        canvas.fill(PixelRect(x: hx + 10 + flick, y: earBaseY, width: 3, height: earBaseHeight), color: fur)
        canvas.setPixel(hx + 11 + flick, earBaseY, color: pink)

        // Rounded head with a narrow chin.
        canvas.fill(PixelRect(x: hx + 3, y: top, width: 7, height: 1), color: fur)
        canvas.fill(PixelRect(x: hx + 1, y: top + 1, width: 11, height: 1), color: fur)
        canvas.fill(PixelRect(x: hx, y: top + 2, width: 13, height: 4), color: fur)
        canvas.fill(PixelRect(x: hx + 1, y: top + 6, width: 11, height: 1), color: fur)
        canvas.fill(PixelRect(x: hx + 2, y: top + 7, width: 9, height: 1), color: fur)
        canvas.fill(PixelRect(x: hx + 3, y: top + 8, width: 7, height: 1), color: fur)
        canvas.fill(PixelRect(x: hx + 5, y: top + 9, width: 3, height: 1), color: fur)
        if morphology == .fluffy {
            canvas.setPixel(hx - 1, top + 6, color: fur)
            canvas.setPixel(hx + 13, top + 6, color: fur)
        }

        // Cheek shading and tabby forehead marks.
        canvas.setPixel(hx + 1, top + 6, color: furDark)
        canvas.setPixel(hx + 11, top + 6, color: furDark)
        canvas.fill(PixelRect(x: hx + 4, y: top + 1, width: 1, height: 2), color: stripe)
        canvas.fill(PixelRect(x: hx + 6, y: top + 1, width: 1, height: 2), color: stripe)
        canvas.fill(PixelRect(x: hx + 8, y: top + 1, width: 1, height: 2), color: stripe)

        drawEyes(&canvas, eyes: eyes, headX: hx, top: top)

        // Cream muzzle, pink nose, tiny mouth or a wide waking yawn.
        canvas.fillEllipse(in: PixelRect(x: hx + 4, y: top + 5, width: 6, height: 3), color: cream)
        canvas.fill(PixelRect(x: hx + 6, y: top + 5, width: 2, height: 1), color: pink)
        if yawning {
            canvas.fill(PixelRect(x: hx + 5, y: top + 6, width: 4, height: 2), color: mouth)
            canvas.fill(PixelRect(x: hx + 6, y: top + 7, width: 2, height: 1), color: pink)
        } else if eyes == .happy {
            canvas.fill(PixelRect(x: hx + 5, y: top + 6, width: 4, height: 1), color: mouth)
            canvas.setPixel(hx + 6, top + 7, color: pink)
            canvas.setPixel(hx + 7, top + 7, color: pink)
        } else {
            canvas.fill(PixelRect(x: hx + 6, y: top + 6, width: 2, height: 1), color: mouth)
        }

        // Blush is what sells "kitten" more than any other pixel.
        canvas.setPixel(hx + 2, top + 5, color: blush)
        canvas.setPixel(hx + 10, top + 5, color: blush)
    }

    private static func drawEyes(
        _ canvas: inout Canvas,
        eyes: CatPose.Eyes,
        headX: Int,
        top: Int
    ) {
        for eyeX in [headX + 2, headX + 8] {
            switch eyes {
            case .open, .happy:
                // 3×2 eyes: a wide glittering top pixel and a green lower
                // pixel. They read as eyes rather than dark rectangles.
                canvas.fill(PixelRect(x: eyeX, y: top + 2, width: 3, height: 1), color: eye)
                canvas.setPixel(eyeX + 1, top + 2, color: eyeShine)
                canvas.fill(PixelRect(x: eyeX, y: top + 3, width: 3, height: 1), color: eye)
                canvas.setPixel(eyeX + 1, top + 3, color: iris)
                if eyes == .happy {
                    canvas.setPixel(eyeX + 2, top + 2, color: eyeShine)
                }
            case .blink:
                canvas.fill(PixelRect(x: eyeX, y: top + 3, width: 3, height: 1), color: eye)
            case .closed:
                canvas.fill(PixelRect(x: eyeX, y: top + 2, width: 3, height: 1), color: eye)
                canvas.setPixel(eyeX + 2, top + 3, color: eye)
            }
        }
    }

    private static func drawSleepingHead(
        _ canvas: inout Canvas,
        morphology: Morphology
    ) {
        let hx = 19
        let top = 13
        let tallEar = morphology == .dog

        // Relaxed ears, laid back and lower than the standing set.
        canvas.setPixel(hx + 2, top - 2, color: fur)
        canvas.fill(PixelRect(x: hx + 1, y: top - 1, width: 3, height: tallEar ? 2 : 1), color: fur)
        canvas.setPixel(hx + 2, top - 1, color: pink)
        canvas.setPixel(hx + 8, top - 2, color: fur)
        canvas.fill(PixelRect(x: hx + 7, y: top - 1, width: 3, height: tallEar ? 2 : 1), color: fur)
        canvas.setPixel(hx + 8, top - 1, color: pink)

        // Head resting low and rounded, cheeks spread against the paws.
        canvas.fill(PixelRect(x: hx + 2, y: top, width: 7, height: 1), color: fur)
        canvas.fill(PixelRect(x: hx + 1, y: top + 1, width: 9, height: 1), color: fur)
        canvas.fill(PixelRect(x: hx, y: top + 2, width: 11, height: 3), color: fur)
        canvas.fill(PixelRect(x: hx + 1, y: top + 5, width: 9, height: 1), color: fur)
        canvas.fill(PixelRect(x: hx + 2, y: top + 6, width: 7, height: 1), color: fur)

        // Closed eyes: a short line with one soft lash at the outer corner.
        canvas.fill(PixelRect(x: hx + 2, y: top + 2, width: 2, height: 1), color: eye)
        canvas.setPixel(hx + 2, top + 3, color: eye)
        canvas.fill(PixelRect(x: hx + 7, y: top + 2, width: 2, height: 1), color: eye)
        canvas.setPixel(hx + 8, top + 3, color: eye)

        // Small muzzle and a tiny pink nose, ending above the paw.
        canvas.fillEllipse(in: PixelRect(x: hx + 3, y: top + 3, width: 5, height: 2), color: cream)
        canvas.fill(PixelRect(x: hx + 4, y: top + 3, width: 2, height: 1), color: pink)
        canvas.fill(PixelRect(x: hx + 4, y: top + 4, width: 2, height: 1), color: mouth)

        // A paw tucked under the chin on the ground row.
        canvas.fill(PixelRect(x: hx + 1, y: top + 6, width: 8, height: 2), color: cream)
        canvas.setPixel(hx + 3, top + 7, color: creamDim)
        canvas.setPixel(hx + 6, top + 7, color: creamDim)

        canvas.setPixel(hx + 1, top + 3, color: blush)
        canvas.setPixel(hx + 9, top + 3, color: blush)
    }

    private static func drawCollar(_ canvas: inout Canvas, top: Int, lean: Int) {
        let hx = 11 + lean
        canvas.fill(PixelRect(x: hx + 3, y: top + 10, width: 8, height: 1), color: collar)
        canvas.fill(PixelRect(x: hx + 6, y: top + 11, width: 2, height: 2), color: bell)
        canvas.setPixel(hx + 6, top + 11, color: bellShine)
        canvas.setPixel(hx + 3, top + 11, color: collarDark)
        canvas.setPixel(hx + 10, top + 11, color: collarDark)
    }

    /// Draws a one-pixel tail with a two-pixel base, a cream tip, and a couple
    /// of dark rings. The centre line is walked in small steps so bends stay
    /// connected instead of turning into dotted diagonal segments.
    private static func drawTail(
        _ canvas: inout Canvas,
        points: [(Int, Int)],
        sway: Int,
        rings: [Int],
        thick: Bool = false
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
            if point.segment == 0 || thick {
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

    static let fur = RGB(hex: 0xE9944F)
    static let furDark = RGB(hex: 0xC9762F)
    static let stripe = RGB(hex: 0xB8611F)
    static let cream = RGB(hex: 0xF6E0BD)
    static let creamDim = RGB(hex: 0xD9BF98)
    static let outline = RGB(hex: 0x2A1A12)
    static let eye = RGB(hex: 0x243047)
    static let iris = RGB(hex: 0x8EB56A)
    static let eyeShine = RGB(hex: 0xFFFFFF)
    static let pink = RGB(hex: 0xE2798B)
    static let blush = RGB(hex: 0xE59A70)
    static let mouth = RGB(hex: 0x6B3A32)
    static let collar = RGB(hex: 0xB5373F)
    static let collarDark = RGB(hex: 0x8E2A31)
    static let bell = RGB(hex: 0xF2C14E)
    static let bellShine = RGB(hex: 0xFFE9A8)
}
