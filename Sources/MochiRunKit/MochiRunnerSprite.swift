import Foundation
import TouchPetKit

public enum MochiRunnerPose: Sendable, Equatable {
    case run
    case jump
    case fall
    case slide
    case dead
}

/// Mochi's runner sprite. It is deliberately smaller and simpler than the
/// sitting rig: at speed the silhouette has to read in one or two frames, and
/// the game needs jump, fall, slide, and crash poses the pet rig never uses.
public enum MochiRunnerSprite {
    public static let width = RunnerTuning.catSpriteWidth
    public static let height = RunnerTuning.catSpriteHeight

    private static let cat = PetCatalog.character(for: .mochi)
    private static let outline = cat.outline
    private static let fur = cat.fur
    private static let furDark = cat.furDark
    private static let stripe = cat.stripe
    private static let cream = cat.cream
    private static let collar = cat.collar
    private static let collarDark = cat.collarDark
    private static let bell = cat.bell
    private static let bellShine = cat.bellShine
    private static let iris = cat.iris
    private static let pink = RGB(hex: 0xE48AA4)

    public static func render(
        _ pose: MochiRunnerPose,
        phase: Double = 0,
        squash: Double = 0
    ) -> Canvas {
        var canvas = Canvas(width: width, height: height)
        let cycle = phase - floor(phase)
        switch pose {
        case .run:
            drawRun(&canvas, phase: cycle, squash: squash)
        case .jump:
            drawAirborne(&canvas, phase: cycle, falling: false)
        case .fall:
            drawAirborne(&canvas, phase: cycle, falling: true)
        case .slide:
            drawSlide(&canvas)
        case .dead:
            drawDead(&canvas)
        }

        canvas.outline(color: outline)
        drawFace(&canvas, pose: pose, phase: cycle)
        return canvas
    }

    // MARK: - Poses

    private static func drawRun(_ canvas: inout Canvas, phase: Double, squash: Double) {
        let bob = runBob(phase)
        let squashDrop = squash > 0.45 ? 1 : 0
        let bodyY = 4 + bob + squashDrop
        let headY = 1 + bob + squashDrop

        drawTail(
            &canvas,
            points: [(4, bodyY + 3), (1, bodyY), (0, bodyY - 2)],
            tip: (0, bodyY - 2)
        )

        let swing = sin(phase * 2 * .pi)
        let opposite = sin((phase + 0.5) * 2 * .pi)
        drawLeg(&canvas, x: 4, top: 9, lift: max(0, Int((opposite * 1.6).rounded())), color: furDark)
        drawLeg(&canvas, x: 7, top: 9, lift: max(0, Int((swing * 1.6).rounded())), color: furDark)

        canvas.fillEllipse(
            in: PixelRect(x: 3, y: bodyY, width: 10, height: 6),
            color: fur
        )
        canvas.fill(PixelRect(x: 5, y: bodyY + 4, width: 6, height: 2), color: cream)

        drawLeg(&canvas, x: 10, top: 9, lift: max(0, Int((opposite * 1.6).rounded())), color: fur)
        drawLeg(&canvas, x: 13, top: 9, lift: max(0, Int((swing * 1.6).rounded())), color: fur)

        drawEars(&canvas, headY: headY)
        canvas.fillEllipse(
            in: PixelRect(x: 9, y: headY, width: 9, height: 8),
            color: fur
        )
        canvas.fillEllipse(
            in: PixelRect(x: 14, y: headY + 4, width: 4, height: 3),
            color: cream
        )
        drawCollar(&canvas, y: headY + 7)
        drawStripes(&canvas, bodyY: bodyY, headY: headY)
    }

    private static func drawAirborne(_ canvas: inout Canvas, phase: Double, falling: Bool) {
        let bodyY = falling ? 4 : 3
        let headY = falling ? 1 : 1

        let tail: [(Int, Int)] = falling
            ? [(4, bodyY + 3), (0, bodyY + 5), (0, bodyY + 7)]
            : [(4, bodyY + 3), (1, bodyY + 1), (2, 0)]
        drawTail(&canvas, points: tail, tip: tail.last!)

        // Tucked legs in the air. The far pair reads darker.
        canvas.fill(PixelRect(x: 4, y: bodyY + 5, width: 2, height: 3), color: furDark)
        canvas.fill(PixelRect(x: 7, y: bodyY + 5, width: 2, height: 3), color: furDark)
        if falling {
            canvas.fill(PixelRect(x: 4, y: bodyY + 8, width: 2, height: 2), color: furDark)
            canvas.fill(PixelRect(x: 7, y: bodyY + 8, width: 2, height: 2), color: furDark)
        }

        canvas.fillEllipse(
            in: PixelRect(x: 3, y: bodyY, width: 10, height: 6),
            color: fur
        )
        canvas.fill(PixelRect(x: 5, y: bodyY + 4, width: 6, height: 2), color: cream)

        canvas.fill(PixelRect(x: 10, y: bodyY + 5, width: 2, height: falling ? 4 : 3), color: fur)
        canvas.fill(PixelRect(x: 13, y: bodyY + 5, width: 2, height: falling ? 4 : 3), color: fur)

        drawEars(&canvas, headY: headY)
        canvas.fillEllipse(
            in: PixelRect(x: 9, y: headY, width: 9, height: 8),
            color: fur
        )
        canvas.fillEllipse(
            in: PixelRect(x: 14, y: headY + 4, width: 4, height: 3),
            color: cream
        )
        drawCollar(&canvas, y: headY + 7)
        drawStripes(&canvas, bodyY: bodyY, headY: headY)

        if !falling {
            // A small speed line under the tail sells the upward arc.
            canvas.setPixel(1, 10, color: cream)
        }
    }

    private static func drawSlide(_ canvas: inout Canvas) {
        let bodyY = 8
        drawTail(
            &canvas,
            points: [(4, bodyY + 2), (1, bodyY + 1), (0, bodyY)],
            tip: (0, bodyY)
        )

        canvas.fillEllipse(
            in: PixelRect(x: 2, y: bodyY, width: 14, height: 5),
            color: fur
        )
        canvas.fill(PixelRect(x: 4, y: bodyY + 3, width: 9, height: 2), color: cream)

        // Flattened ears and a low head.
        canvas.fill(PixelRect(x: 9, y: 5, width: 4, height: 2), color: furDark)
        canvas.fill(PixelRect(x: 14, y: 5, width: 4, height: 2), color: fur)
        canvas.fillEllipse(
            in: PixelRect(x: 10, y: 6, width: 8, height: 6),
            color: fur
        )
        canvas.fillEllipse(
            in: PixelRect(x: 14, y: 9, width: 4, height: 2),
            color: cream
        )

        canvas.fill(PixelRect(x: 4, y: 10, width: 2, height: 3), color: furDark)
        canvas.fill(PixelRect(x: 7, y: 10, width: 2, height: 3), color: furDark)
        canvas.fill(PixelRect(x: 11, y: 10, width: 2, height: 3), color: fur)
        canvas.fill(PixelRect(x: 13, y: 10, width: 2, height: 3), color: fur)

        drawCollar(&canvas, y: 10)
        drawStripes(&canvas, bodyY: bodyY, headY: 6)
    }

    private static func drawDead(_ canvas: inout Canvas) {
        let bodyY = 9
        drawTail(
            &canvas,
            points: [(4, 11), (1, 11), (0, 12)],
            tip: (0, 12)
        )

        // Legs in the air.
        canvas.fill(PixelRect(x: 4, y: 5, width: 2, height: 4), color: furDark)
        canvas.fill(PixelRect(x: 7, y: 5, width: 2, height: 4), color: furDark)
        canvas.fill(PixelRect(x: 10, y: 6, width: 2, height: 3), color: fur)
        canvas.fill(PixelRect(x: 13, y: 6, width: 2, height: 3), color: fur)

        canvas.fillEllipse(
            in: PixelRect(x: 3, y: bodyY, width: 11, height: 4),
            color: fur
        )
        canvas.fill(PixelRect(x: 4, y: bodyY + 2, width: 8, height: 2), color: cream)

        canvas.fillEllipse(
            in: PixelRect(x: 11, y: 7, width: 7, height: 6),
            color: fur
        )
        canvas.fillEllipse(
            in: PixelRect(x: 15, y: 9, width: 3, height: 2),
            color: cream
        )

        canvas.fill(PixelRect(x: 11, y: 10, width: 4, height: 1), color: collar)
        canvas.fill(PixelRect(x: 13, y: 11, width: 2, height: 1), color: bell)
        drawStripes(&canvas, bodyY: bodyY, headY: 7)
    }

    // MARK: - Pieces

    private static func drawTail(
        _ canvas: inout Canvas,
        points: [(Int, Int)],
        tip: (Int, Int)
    ) {
        for index in 0..<(points.count - 1) {
            canvas.drawLine(
                fromX: points[index].0,
                fromY: points[index].1,
                toX: points[index + 1].0,
                toY: points[index + 1].1,
                thickness: 2,
                color: furDark
            )
        }
        canvas.setPixel(tip.0, tip.1, color: cream)
    }

    private static func drawLeg(
        _ canvas: inout Canvas,
        x: Int,
        top: Int,
        lift: Int,
        color: RGB
    ) {
        let bottom = max(top, 12 - max(0, lift))
        canvas.fill(
            PixelRect(x: x, y: top, width: 2, height: bottom - top + 1),
            color: color
        )
        canvas.fill(PixelRect(x: x, y: bottom, width: 2, height: 1), color: cream)
    }

    private static func drawEars(_ canvas: inout Canvas, headY: Int) {
        // Far ear, then the near ear. The head is drawn over their bases.
        canvas.fill(PixelRect(x: 10, y: headY - 1, width: 1, height: 1), color: furDark)
        canvas.fill(PixelRect(x: 9, y: headY, width: 3, height: 2), color: furDark)
        canvas.setPixel(9, headY, color: pink)

        canvas.fill(PixelRect(x: 15, y: headY - 1, width: 1, height: 1), color: fur)
        canvas.fill(PixelRect(x: 14, y: headY, width: 4, height: 2), color: fur)
        canvas.setPixel(15, headY, color: pink)
        canvas.setPixel(16, headY, color: pink)
    }

    private static func drawCollar(_ canvas: inout Canvas, y: Int) {
        canvas.fill(PixelRect(x: 9, y: y, width: 4, height: 1), color: collar)
        canvas.fill(PixelRect(x: 10, y: y + 1, width: 3, height: 1), color: collarDark)
        canvas.fill(PixelRect(x: 10, y: y + 1, width: 2, height: 2), color: bell)
        canvas.setPixel(10, y + 1, color: bellShine)
    }

    private static func drawStripes(_ canvas: inout Canvas, bodyY: Int, headY: Int) {
        canvas.fill(PixelRect(x: 5, y: bodyY + 1, width: 1, height: 2), color: stripe)
        canvas.fill(PixelRect(x: 7, y: bodyY + 1, width: 1, height: 1), color: stripe)
        canvas.fill(PixelRect(x: 8, y: bodyY + 3, width: 1, height: 1), color: stripe)
        canvas.fill(PixelRect(x: 11, y: headY + 1, width: 1, height: 1), color: stripe)
    }

    private static func drawFace(_ canvas: inout Canvas, pose: MochiRunnerPose, phase: Double) {
        switch pose {
        case .slide:
            drawEye(&canvas, x: 14, y: 8, closed: false)
            canvas.setPixel(17, 10, color: pink)
            canvas.fill(PixelRect(x: 15, y: 11, width: 2, height: 1), color: cream)
        case .dead:
            drawDeadEye(&canvas, x: 13, y: 9)
            drawDeadEye(&canvas, x: 16, y: 10)
            canvas.fill(PixelRect(x: 16, y: 11, width: 2, height: 1), color: cream)
        case .run, .jump, .fall:
            let bob = pose == .run ? runBob(phase) : 0
            drawEye(&canvas, x: 13, y: 4 + bob, closed: false)
            canvas.setPixel(16, 6 + bob, color: pink)
            canvas.fill(PixelRect(x: 15, y: 7 + bob, width: 1, height: 1), color: outline)
            canvas.setPixel(17, 6 + bob, color: outline)
        }
    }

    private static func runBob(_ phase: Double) -> Int {
        Int(phase * 4) & 3 == 1 ? -1 : 0
    }

    private static func drawEye(_ canvas: inout Canvas, x: Int, y: Int, closed: Bool) {
        if closed {
            canvas.fill(PixelRect(x: x, y: y + 1, width: 2, height: 1), color: outline)
            return
        }
        canvas.fill(PixelRect(x: x - 1, y: y, width: 3, height: 3), color: outline)
        canvas.fill(PixelRect(x: x, y: y, width: 2, height: 2), color: cream)
        canvas.setPixel(x + 1, y, color: iris)
        canvas.setPixel(x + 1, y + 1, color: outline)
    }

    private static func drawDeadEye(_ canvas: inout Canvas, x: Int, y: Int) {
        canvas.setPixel(x, y, color: outline)
        canvas.setPixel(x + 1, y + 1, color: outline)
        canvas.setPixel(x + 1, y, color: outline)
        canvas.setPixel(x, y + 1, color: outline)
    }
}
