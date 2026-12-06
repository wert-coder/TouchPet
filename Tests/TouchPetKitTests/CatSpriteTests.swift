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

    @Test("standing is a wide four-paw side profile")
    func standingIsQuadruped() {
        let canvas = CatSprite.render(CatPose())

        var minX = canvas.width
        var maxX = 0
        var minY = canvas.height
        var maxY = 0
        for y in 0..<canvas.height {
            for x in 0..<canvas.width where canvas.alpha(atX: x, y: y) > 0 {
                minX = min(minX, x)
                maxX = max(maxX, x)
                minY = min(minY, y)
                maxY = max(maxY, y)
            }
        }

        #expect(maxX - minX > maxY - minY)
        #expect(pawRuns(canvas) == 4)
    }

    @Test("sitting is front-facing and leaves two paws on the ground")
    func sittingPoseIsDistinct() {
        var sitting = CatPose()
        sitting.sitting = true
        let standingCanvas = CatSprite.render(CatPose())
        let sittingCanvas = CatSprite.render(sitting)

        #expect(standingCanvas != sittingCanvas)
        #expect(pawRuns(sittingCanvas) == 2)
    }

    @Test("sitting keeps a compact pear silhouette")
    func sittingStaysCompact() {
        var sitting = CatPose()
        sitting.sitting = true
        let canvas = CatSprite.render(sitting)

        // The old sit was two wide haunch balls. Measure the torso only (the
        // curled tail lives to the right) and keep it close to head width.
        var widestBodyRow = 0
        for y in 10..<19 {
            var first = canvas.width
            var last = -1
            for x in 2..<25 where canvas.alpha(atX: x, y: y) > 0 {
                first = min(first, x)
                last = max(last, x)
            }
            if last >= first {
                widestBodyRow = max(widestBodyRow, last - first + 1)
            }
        }
        #expect(widestBodyRow <= 17)
    }

    @Test("sleeping is a low curled loaf with two ground paws")
    func sleepingIsCurled() {
        var sleeping = CatPose()
        sleeping.sleeping = true
        let canvas = CatSprite.render(sleeping)

        var minX = canvas.width
        var maxX = 0
        var minY = canvas.height
        var maxY = 0
        for y in 0..<canvas.height {
            for x in 0..<canvas.width where canvas.alpha(atX: x, y: y) > 0 {
                minX = min(minX, x)
                maxX = max(maxX, x)
                minY = min(minY, y)
                maxY = max(maxY, y)
            }
        }

        #expect(maxX - minX > maxY - minY)
        #expect(maxY - minY <= 16)
        #expect(pawRuns(canvas) == 2)
    }

    @Test("the standing cat wears a collar and bell")
    func collarIsPresent() {
        let canvas = CatSprite.render(CatPose())
        var collarPixels = 0
        var bellPixels = 0
        for y in 0..<canvas.height {
            for x in 0..<canvas.width {
                if canvas.color(atX: x, y: y) == CatSprite.collar {
                    collarPixels += 1
                } else if canvas.color(atX: x, y: y) == CatSprite.bell {
                    bellPixels += 1
                }
            }
        }
        #expect(collarPixels >= 4)
        #expect(bellPixels >= 2)
    }

    @Test("the turn crouch changes the silhouette")
    func turnSquash() {
        var turning = CatPose()
        turning.turn = 1
        #expect(CatSprite.render(CatPose()) != CatSprite.render(turning))
    }

    @Test("ear flick, yawn, and settle change the sprite")
    func expressionDetails() {
        var flick = CatPose()
        flick.earFlick = 1
        var yawn = CatPose()
        yawn.yawning = true
        var settling = CatPose()
        settling.sitting = true
        settling.settle = 1

        #expect(CatSprite.render(flick) != CatSprite.render(CatPose()))
        #expect(CatSprite.render(yawn) != CatSprite.render(CatPose()))

        var sitting = CatPose()
        sitting.sitting = true
        #expect(CatSprite.render(settling) != CatSprite.render(sitting))
    }

    @Test("chase speed pulls the ears back")
    func runningPoseDiffers() {
        var running = CatPose()
        running.moving = true
        running.running = true
        running.walkPhase = 0.25
        var walking = running
        walking.running = false
        #expect(CatSprite.render(running) != CatSprite.render(walking))
    }

    /// Cream paws are the only pale pixels on the ground row. Counting runs
    /// verifies the four ground contacts without the outline merging them.
    private func pawRuns(_ canvas: Canvas) -> Int {
        var runs = 0
        var previous = false
        for x in 0..<canvas.width {
            let color = canvas.color(atX: x, y: CatSprite.baselineRow)
            let isPaw = (color?.red ?? 0) > 190
                && (color?.green ?? 0) > 165
                && (color?.blue ?? 0) > 130
            if isPaw && !previous { runs += 1 }
            previous = isPaw
        }
        return runs
    }
}
