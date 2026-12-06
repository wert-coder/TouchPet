import Testing
@testable import TouchPetKit

@Suite("CatSprite")
struct CatSpriteTests {
    private func opaquePixelCount(_ canvas: Canvas) -> Int {
        var count = 0
        for y in 0..<canvas.height {
            for x in 0..<canvas.width where canvas.alpha(atX: x, y: y) > 0 {
                count += 1
            }
        }
        return count
    }

    @Test("every pose renders a substantial, outlined silhouette")
    func posesRender() {
        var sitting = CatPose()
        sitting.sitting = true

        var sleeping = CatPose()
        sleeping.sleeping = true

        var walking = CatPose()
        walking.moving = true
        walking.walkPhase = 0.25

        for pose in [CatPose(), sitting, sleeping, walking] {
            let canvas = CatSprite.render(pose)
            #expect(canvas.width == CatSprite.width)
            #expect(canvas.height == CatSprite.height)
            #expect(opaquePixelCount(canvas) > 120)
        }
    }

    @Test("the cat reaches the ground baseline")
    func touchesBaseline() {
        let canvas = CatSprite.render(CatPose())
        let row = CatSprite.baselineRow
        var bottomHasInk = false
        for x in 0..<canvas.width where canvas.alpha(atX: x, y: row) > 0 {
            bottomHasInk = true
        }
        #expect(bottomHasInk)
    }

    @Test("happy eyes differ from open eyes")
    func eyeStatesDiffer() {
        let open = CatSprite.render(CatPose())
        var happyPose = CatPose()
        happyPose.eyes = .happy
        let happy = CatSprite.render(happyPose)
        #expect(open != happy)
    }

    @Test("walking legs alternate with the walk phase")
    func walkCycleAlternates() {
        var first = CatPose()
        first.moving = true
        first.walkPhase = 0.1
        var second = CatPose()
        second.moving = true
        second.walkPhase = 0.6
        #expect(CatSprite.render(first) != CatSprite.render(second))
    }

    @Test("tail sway changes the silhouette")
    func tailSways() {
        var left = CatPose()
        left.tailSway = -1.4
        var right = CatPose()
        right.tailSway = 1.4
        #expect(CatSprite.render(left) != CatSprite.render(right))
    }

    @Test("sitting lowers the head and widens the base")
    func sittingPoseIsDistinct() {
        var sitting = CatPose()
        sitting.sitting = true
        let standingCanvas = CatSprite.render(CatPose())
        let sittingCanvas = CatSprite.render(sitting)

        func bottomRowInk(_ canvas: Canvas) -> Int {
            var count = 0
            for x in 0..<canvas.width where canvas.alpha(atX: x, y: CatSprite.baselineRow) > 0 {
                count += 1
            }
            return count
        }

        #expect(standingCanvas != sittingCanvas)
        #expect(bottomRowInk(sittingCanvas) > bottomRowInk(standingCanvas))
    }
}
