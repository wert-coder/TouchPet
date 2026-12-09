import Testing
import TouchPetKit
@testable import MochiRunKit

@Suite("Runner game")
struct RunnerGameTests {
    private func advance(_ game: inout RunnerGame, seconds: Double) {
        let step = 1.0 / 60.0
        var remaining = seconds
        while remaining > 0 {
            let delta = min(step, remaining)
            game.update(deltaTime: delta)
            remaining -= delta
        }
    }

    @Test("the title screen scrolls but does not spawn obstacles")
    func readyState() {
        var game = RunnerGame(width: 620, seed: 1)
        #expect(game.phase == .ready)
        #expect(game.score == 0)
        #expect(game.obstacles.isEmpty)

        advance(&game, seconds: 1)
        #expect(game.scroll > 0)
        #expect(game.obstacles.isEmpty)
        #expect(game.score == 0)
    }

    @Test("starting fills the course ahead without dropping an obstacle on the cat")
    func startAndInitialCourse() {
        var game = RunnerGame(width: 620, seed: 2)
        game.start()
        #expect(game.phase == .running)
        #expect(game.obstacles.isEmpty)

        game.update(deltaTime: 1.0 / 30.0)
        #expect(!game.obstacles.isEmpty)
        let nearest = game.obstacles
            .map { game.screenX(of: $0) }
            .min() ?? 0
        #expect(nearest > game.catX + 140)
    }

    @Test("a jump leaves the ground, rises, and lands")
    func jumpArc() {
        var game = RunnerGame(width: 620, seed: 3)
        game.start()
        game.pressJump()
        #expect(!game.player.grounded)

        advance(&game, seconds: 0.12)
        #expect(game.player.y > 2)

        advance(&game, seconds: 1.4)
        #expect(game.player.grounded)
        #expect(game.player.y == 0)
    }

    @Test("holding jump clears more height than tapping")
    func variableJumpHeight() {
        var tap = RunnerGame(width: 620, seed: 4)
        var held = RunnerGame(width: 620, seed: 4)
        tap.start()
        held.start()

        tap.pressJump()
        tap.releaseJump()
        held.pressJump()

        advance(&tap, seconds: 0.35)
        advance(&held, seconds: 0.35)
        #expect(held.player.y > tap.player.y + 1)
    }

    @Test("a full jump stays inside the 30 px bar")
    func jumpCeiling() {
        var game = RunnerGame(width: 620, seed: 4)
        game.start()
        game.pressJump()

        var peak = 0.0
        for _ in 0..<40 {
            game.update(deltaTime: 1.0 / 60.0)
            peak = max(peak, game.player.y)
        }
        // Sprite height 13 + apex must fit under the 30 px bar, but the jump
        // should actually use that headroom instead of topping out at 10 px.
        #expect(peak > 11.5)
        #expect(peak <= 12)
        #expect(game.player.grounded == false || peak > 0)
    }

    @Test("sliding swaps the hitbox height for length")
    func slideHitbox() {
        var game = RunnerGame(width: 620, seed: 5)
        game.start()
        let standing = game.catRect
        #expect(standing.height == 10)

        game.pressSlide()
        game.update(deltaTime: 1.0 / 60.0)
        #expect(game.player.sliding)
        #expect(game.catRect.height == 5)
        #expect(game.catRect.width > standing.width)

        game.releaseSlide()
        advance(&game, seconds: 0.7)
        #expect(!game.player.sliding)
    }

    @Test("a swipe still becomes a slide at the top of a jump")
    func lateSwipeSlides() {
        var game = RunnerGame(width: 620, seed: 10)
        game.start()
        game.pressJump()
        advance(&game, seconds: 0.25)
        #expect(game.player.y > 8)
        #expect(!game.player.grounded)

        // Even a natural, slower swipe must win over the touch-down jump.
        game.pressSlide()
        #expect(game.player.grounded)
        #expect(game.player.sliding)
        #expect(game.player.y == 0)
    }

    @Test("a downward swipe cancels a fresh jump into a slide")
    func swipeCancelsFreshJump() {
        var game = RunnerGame(width: 620, seed: 9)
        game.start()
        game.pressJump()
        advance(&game, seconds: 0.05)
        #expect(!game.player.grounded)

        // The jump starts on touch-down; a swipe recognized a few frames later
        // must still put the cat on the ground in the slide pose.
        game.pressSlide()
        #expect(game.player.grounded)
        #expect(game.player.sliding)
        #expect(game.player.y == 0)

        game.releaseSlide()
        advance(&game, seconds: 0.7)
        #expect(game.player.grounded)
        #expect(!game.player.sliding)
    }

    @Test("the game advances the same at 30 and 60 fps")
    func frameRateIndependence() {
        var slow = RunnerGame(width: 620, seed: 12)
        var fast = RunnerGame(width: 620, seed: 12)
        slow.start()
        fast.start()
        slow.pressJump()
        fast.pressJump()

        for _ in 0..<15 {
            slow.update(deltaTime: 1.0 / 30.0)
        }
        for _ in 0..<30 {
            fast.update(deltaTime: 1.0 / 60.0)
        }

        #expect(abs(slow.player.y - fast.player.y) < 0.000_001)
        #expect(abs(slow.scroll - fast.scroll) < 0.000_001)
        #expect(slow.phase == fast.phase)
    }

    @Test("a branch kills a running cat but passes over a sliding one")
    func branchNeedsSlide() {
        var running = RunnerGame(width: 620, seed: 6)
        running.start()
        running.insertObstacleForTesting(.branch, screenOffset: 2)
        running.update(deltaTime: 1.0 / 60.0)
        #expect(running.phase == .dead)

        var sliding = RunnerGame(width: 620, seed: 6)
        sliding.start()
        sliding.pressSlide()
        sliding.insertObstacleForTesting(.branch, screenOffset: 2)
        sliding.update(deltaTime: 1.0 / 60.0)
        #expect(sliding.phase == .running)

        // A branch must be slid under, not threaded. It should not pay the
        // risky-jump near-miss bonus.
        advance(&sliding, seconds: 0.4)
        #expect(sliding.phase == .running)
        #expect(sliding.nearMisses == 0)
    }

    @Test("no jump clears a branch; the overhang must be slid under")
    func branchCannotBeJumped() {
        for lead in [10.0, 30.0, 60.0, 90.0] {
            var game = RunnerGame(width: 620, seed: 7)
            game.start()
            game.placeObstacle(.branch, screenOffset: lead)
            game.pressJump()
            // Hold the jump: the highest arc is the one a player would try.
            for _ in 0..<90 where game.phase == .running {
                game.update(deltaTime: 1.0 / 60.0)
            }
            #expect(game.phase == .dead)
        }
    }

    @Test("a tight jump over a rock earns a near miss")
    func nearMiss() {
        var game = RunnerGame(width: 620, seed: 6)
        game.start()
        game.pressJump()
        // Meet the rock just after takeoff, when the cat has only a pixel of
        // clearance. The old timing assumed the shallower 0.1.1 jump.
        advance(&game, seconds: 0.10)
        game.placeObstacle(.rock, screenOffset: 6)
        advance(&game, seconds: 0.30)
        #expect(game.phase == .running)
        #expect(game.nearMisses == 1)
    }

    @Test("a clean high jump does not earn a near miss")
    func noNearMissForCleanJump() {
        var game = RunnerGame(width: 620, seed: 6)
        game.start()
        game.pressJump()
        // Pass the rock while the cat is already high and still rising, so the
        // whole pass stays more than two pixels clear.
        advance(&game, seconds: 0.15)
        game.placeObstacle(.rock, screenOffset: 6)
        advance(&game, seconds: 0.30)
        #expect(game.phase == .running)
        #expect(game.nearMisses == 0)
    }

    @Test("a tapped jump clears the tallest ground hazard")
    func tappedJumpClearsTallestHazard() {
        var game = RunnerGame(width: 620, seed: 6)
        game.start()
        game.pressJump()
        game.releaseJump()
        let groundHazards = RunnerObstacleKind.allCases.filter { !$0.isAerial }
        #expect(
            groundHazards.allSatisfy {
                $0.size.height <= RunnerObstacleKind.thorn.size.height
            }
        )
        game.placeObstacle(.thorn, screenOffset: 28)
        advance(&game, seconds: 0.6)
        #expect(game.phase == .running)
    }

    @Test("hitting a rock ends the run")
    func rockCollision() {
        var game = RunnerGame(width: 620, seed: 7)
        game.start()
        game.insertObstacleForTesting(.rock, screenOffset: 2)
        game.update(deltaTime: 1.0 / 60.0)
        #expect(game.phase == .dead)
        #expect(game.deathElapsed == 0)
    }

    @Test("a shield fades after its seven seconds")
    func shieldExpiry() {
        var game = RunnerGame(width: 620, seed: 21)
        game.start()
        // Widen the bar so the spawner's horizon stays far ahead; the shield
        // should be measured without an obstacle stealing the hit.
        game.resize(width: 2_000)
        game.placeFish(y: 19, screenOffset: 2, golden: true)
        game.update(deltaTime: 1.0 / 60.0)
        #expect(game.player.shield == RunnerTuning.shieldSeconds)

        advance(&game, seconds: 6.9)
        #expect(game.player.shield > 0)
        advance(&game, seconds: 0.2)
        #expect(game.player.shield == 0)
        #expect(game.phase == .running)
    }

    @Test("a golden fish grants one shield hit")
    func shieldAbsorbsOneHit() {
        var game = RunnerGame(width: 620, seed: 8)
        game.start()
        game.insertFishForTesting(y: 19, screenOffset: 2, golden: true)
        game.update(deltaTime: 1.0 / 60.0)
        #expect(game.goldenFishCollected == 1)
        #expect(game.player.shield > 0)

        game.insertObstacleForTesting(.rock, screenOffset: 2)
        game.update(deltaTime: 1.0 / 60.0)
        #expect(game.phase == .running)
        #expect(game.player.shield == 0)

        advance(&game, seconds: 1.1)
        game.insertObstacleForTesting(.rock, screenOffset: 2)
        game.update(deltaTime: 1.0 / 60.0)
        #expect(game.phase == .dead)
    }

    @Test("the golden fish must be jumped for")
    func goldenFishRequiresJump() {
        var grounded = RunnerGame(width: 620, seed: 11)
        grounded.start()
        grounded.resize(width: 2_000)
        grounded.placeFish(y: RunnerTuning.goldenFishY, screenOffset: 20, golden: true)
        advance(&grounded, seconds: 0.4)
        #expect(grounded.goldenFishCollected == 0)

        var jumper = RunnerGame(width: 620, seed: 11)
        jumper.start()
        jumper.resize(width: 2_000)
        jumper.placeFish(y: RunnerTuning.goldenFishY, screenOffset: 20, golden: true)
        jumper.pressJump()
        advance(&jumper, seconds: 0.4)
        #expect(jumper.goldenFishCollected == 1)
    }

    @Test("a golden fish cannot refresh an active shield")
    func goldenFishDoesNotRefreshShield() {
        var game = RunnerGame(width: 620, seed: 22)
        game.start()
        game.resize(width: 2_000)
        game.placeFish(y: 19, screenOffset: 2, golden: true)
        game.update(deltaTime: 1.0 / 60.0)
        #expect(game.player.shield == RunnerTuning.shieldSeconds)

        advance(&game, seconds: 1.0)
        game.placeFish(y: 19, screenOffset: 2, golden: true)
        game.update(deltaTime: 1.0 / 60.0)
        #expect(game.goldenFishCollected == 2)
        #expect(game.player.shield < RunnerTuning.shieldSeconds - 0.5)
    }

    @Test("golden fish are rarer than the shield lasts")
    func goldenFishCadence() {
        // At top speed the minimum gap must outlast the full shield, or the
        // next fish can always refresh it and the player becomes immortal.
        #expect(
            RunnerTuning.goldenFishGap.lowerBound
                > RunnerTuning.shieldSeconds * RunnerTuning.maxSpeed
        )
    }

    @Test("collecting fish adds score and removes the pickup")
    func fishCollection() {
        var game = RunnerGame(width: 620, seed: 9)
        game.start()
        game.insertFishForTesting(y: 19, screenOffset: 2)
        game.update(deltaTime: 1.0 / 60.0)

        #expect(game.fishCollected == 1)
        #expect(game.fish.isEmpty)
        #expect(game.score >= 12)
    }

    @Test("distance raises the score")
    func distanceScore() {
        var game = RunnerGame(width: 620, seed: 10)
        game.start()
        advance(&game, seconds: 0.5)
        let first = game.score
        advance(&game, seconds: 0.5)
        #expect(game.score > first)
    }

    @Test("speed ramps up from the starting pace")
    func speedRamp() {
        var game = RunnerGame(width: 620, seed: 11)
        game.start()
        #expect(game.speed == RunnerTuning.startSpeed)
        advance(&game, seconds: 1)
        #expect(game.speed > RunnerTuning.startSpeed)
    }

    @Test("the same seed and inputs replay exactly")
    func deterministic() {
        var a = RunnerGame(width: 620, seed: 42)
        var b = RunnerGame(width: 620, seed: 42)
        a.start()
        b.start()

        for _ in 0..<180 {
            a.update(deltaTime: 1.0 / 30.0)
            b.update(deltaTime: 1.0 / 30.0)
        }

        #expect(a.phase == b.phase)
        #expect(a.score == b.score)
        #expect(a.scroll == b.scroll)
        #expect(a.obstacles.map(\.worldX) == b.obstacles.map(\.worldX))
        #expect(a.fish.map(\.worldX) == b.fish.map(\.worldX))
    }

    @Test("restart clears the run but keeps the camera moving")
    func restart() {
        var game = RunnerGame(width: 620, seed: 12)
        game.start()
        advance(&game, seconds: 1)
        let camera = game.scroll
        #expect(game.distance > 0)

        game.restart()
        #expect(game.phase == .running)
        #expect(game.distance == 0)
        #expect(game.score == 0)
        #expect(game.obstacles.isEmpty)
        #expect(game.fish.isEmpty)
        #expect(game.scroll >= camera)
    }

    @Test("a fish trail rises and falls in a readable arc")
    func fishTrail() {
        var game = RunnerGame(width: 620, seed: 20)
        game.start()
        game.placeFishTrail(count: 5, screenOffset: 20)

        let xs = game.fish.map { game.screenX(of: $0) }
        #expect(xs.count == 5)
        #expect(xs == xs.sorted())
        for index in 1..<xs.count {
            #expect(abs((xs[index] - xs[index - 1]) - 11) < 0.001)
        }
        #expect(game.fish.map(\.y) == [18, 14, 12, 14, 18])
    }

    @Test("spawned hazard groups always leave room to react")
    func spawnFairness() {
        var game = RunnerGame(width: 620, seed: 23)
        game.start()
        var spawned: [RunnerObstacle] = []

        // Let the spawner run for fifteen seconds and clear the course each
        // frame so the cat never dies. This records the real spawn stream
        // without timing the test to a particular jump.
        for _ in 0..<450 {
            game.update(deltaTime: 1.0 / 30.0)
            spawned.append(contentsOf: game.obstacles)
            game.removeObstaclesForTesting()
        }
        #expect(spawned.count >= 8)

        // Group hazards the way a player reads them: rocks close enough to
        // clear in one jump are one demand, not two. Every group gap must
        // leave at least a beat to land and react to what comes next.
        var clusters: [(start: Double, end: Double)] = []
        for obstacle in spawned.sorted(by: { $0.worldX < $1.worldX }) {
            let start = obstacle.worldX
            let end = start + Double(obstacle.size.width)
            if let last = clusters.last, start <= last.end + 40 {
                clusters[clusters.count - 1].end = max(last.end, end)
            } else {
                clusters.append((start, end))
            }
        }
        #expect(clusters.count >= 4)
        for (previous, next) in zip(clusters, clusters.dropFirst()) {
            #expect(next.start - previous.end >= 90)
        }
    }

    @Test("aerial obstacles hang at head height and ground obstacles sit on the ground")
    func obstacleGeometry() {
        #expect(RunnerObstacleKind.branch.topRow == RunnerTuning.branchTop)
        // The limb ends above the slide hitbox, which leaves the low gap clear.
        #expect(RunnerObstacleKind.branch.topRow + RunnerObstacleKind.branch.size.height <= 16)
        #expect(RunnerObstacleKind.rock.topRow == RunnerTuning.groundY - 7)
    }
}

@Suite("Runner renderer")
struct RunnerRendererTests {
    @Test("a frame is exactly one Touch Bar canvas")
    func dimensions() {
        let game = RunnerGame(width: 620, seed: 1)
        let canvas = RunnerRenderer.render(game: game, width: 620, hour: 12, time: 1)
        #expect(canvas.width == 620)
        #expect(canvas.height == 30)
        #expect(canvas.alpha(atX: 300, y: 28) > 0)
    }

    @Test("day and night produce different frames")
    func timeOfDay() {
        let game = RunnerGame(width: 620, seed: 1)
        let day = RunnerRenderer.render(game: game, width: 620, hour: 12, time: 2)
        let night = RunnerRenderer.render(game: game, width: 620, hour: 23, time: 2)
        #expect(day.pixels != night.pixels)
    }

    @Test("ground hazards stay bright against the night ground")
    func nightHazardsRemainVisible() {
        func brightness(_ color: RGB) -> Int {
            (2126 * Int(color.red) + 7152 * Int(color.green) + 722 * Int(color.blue)) / 10_000
        }

        let empty = RunnerGame(width: 620, seed: 1)
        let emptyNight = RunnerRenderer.render(game: empty, width: 620, hour: 23, time: 0)
        guard let ground = emptyNight.color(atX: 300, y: 28) else {
            Issue.record("the night ground must be opaque")
            return
        }
        let groundBrightness = brightness(ground)

        // Keep the samples left of the ready panel, which is drawn over the
        // middle of the bar.
        for (index, kind) in [RunnerObstacleKind.rock, .stump, .thorn].enumerated() {
            var game = RunnerGame(width: 620, seed: 1)
            let offset = 50 + index * 30
            let x = Int(RunnerTuning.catX) + offset
            game.placeObstacle(kind, screenOffset: Double(offset))
            let canvas = RunnerRenderer.render(game: game, width: 620, hour: 23, time: 0)

            var brightest = 0
            for px in (x - 3)...(x + 13) {
                for py in 12...24 {
                    if let color = canvas.color(atX: px, y: py) {
                        brightest = max(brightest, brightness(color))
                    }
                }
            }

            // The undimmed rim must stand well clear of the night grass; a
            // rock that fades into the ground is the bug this guards against.
            #expect(brightest > groundBrightness + 100)
        }
    }

    @Test("running frames show obstacles, fish, and the cat")
    func runningFrameHasContent() {
        var game = RunnerGame(width: 620, seed: 14)
        game.start()
        for _ in 0..<3 {
            game.update(deltaTime: 1.0 / 30.0)
        }
        let canvas = RunnerRenderer.render(
            game: game,
            width: 620,
            hour: 10.5,
            time: game.animationTime
        )
        #expect(canvas.alpha(atX: Int(game.catX), y: 18) > 0)
        #expect(!game.obstacles.isEmpty)
    }

    @Test("game over draws a panel even after the crash frame")
    func gameOverPanel() {
        var game = RunnerGame(width: 620, seed: 15)
        game.start()
        game.insertObstacleForTesting(.rock, screenOffset: 2)
        game.update(deltaTime: 1.0 / 30.0)
        for _ in 0..<9 {
            game.update(deltaTime: 1.0 / 30.0)
        }
        #expect(game.phase == .dead)
        let canvas = RunnerRenderer.render(
            game: game,
            width: 620,
            hour: 17,
            time: game.animationTime,
            best: 500,
            newBest: false
        )
        #expect(canvas.alpha(atX: 310, y: 14) > 0)
    }

    @Test("the new-best flag changes the title colour")
    func newBestPanel() {
        var game = RunnerGame(width: 620, seed: 16)
        game.start()
        // The panel only crowns a run that actually scored.
        for _ in 0..<15 {
            game.update(deltaTime: 1.0 / 30.0)
        }
        game.insertObstacleForTesting(.rock, screenOffset: 2)
        game.update(deltaTime: 1.0 / 30.0)
        for _ in 0..<9 {
            game.update(deltaTime: 1.0 / 30.0)
        }
        #expect(game.score > 0)
        let normal = RunnerRenderer.render(
            game: game,
            width: 620,
            hour: 17,
            time: game.animationTime,
            best: 500,
            newBest: false
        )
        let best = RunnerRenderer.render(
            game: game,
            width: 620,
            hour: 17,
            time: game.animationTime,
            best: 500,
            newBest: true
        )
        #expect(normal.pixels != best.pixels)
    }
}

@Suite("Runner art")
struct RunnerArtTests {
    @Test("every pose fits the runner canvas")
    func posesFit() {
        for pose in [MochiRunnerPose.run, .jump, .fall, .slide, .dead] {
            let sprite = MochiRunnerSprite.render(pose, phase: 0.3)
            #expect(sprite.width == 18)
            #expect(sprite.height == 13)
            #expect(sprite.pixels.contains { $0 != 0 })
        }
    }

    @Test("run frames animate and the slide is genuinely low")
    func poseDifferences() {
        let first = MochiRunnerSprite.render(.run, phase: 0)
        let second = MochiRunnerSprite.render(.run, phase: 0.25)
        #expect(first.pixels != second.pixels)

        let slide = MochiRunnerSprite.render(.slide)
        for y in 0..<4 {
            for x in 0..<18 {
                #expect(slide.alpha(atX: x, y: y) == 0)
            }
        }
    }

    @Test("the icon is rounded and has a ten-slot iconset")
    func icon() {
        let icon = MochiRunIcon.icon()
        #expect(icon.width == 32)
        #expect(icon.height == 32)
        #expect(icon.alpha(atX: 0, y: 0) == 0)
        #expect(icon.alpha(atX: 16, y: 16) > 0)
        #expect(MochiRunIcon.iconset().count == 10)
    }
}
