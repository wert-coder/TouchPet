import Foundation
import Testing
@testable import TouchPetKit

@Suite("Canopy shake")
struct CanopyShakeTests {
    private func sittingState(x: Double = 300) -> SceneState {
        var pose = CatPose()
        pose.sitting = true
        return SceneState(catX: x, catPose: pose)
    }

    private func render(
        scene: SceneID = .cherryMeadow,
        shake: CanopyShake? = nil,
        time: Double = 9,
        width: Int = 620
    ) -> Canvas {
        WorldRenderer.render(
            state: sittingState(),
            options: SceneOptions(
                width: width,
                hour: 10.5,
                time: time,
                canopyShake: shake
            ),
            selection: WorldSelection(scene: scene, character: .mochi)
        )
    }

    private func fingerprint(_ canvas: Canvas) -> UInt64 {
        var hash: UInt64 = 0xcbf2_9ce4_8422_2325
        for byte in canvas.pixels {
            hash ^= UInt64(byte)
            hash &*= 0x0000_0100_0000_01b3
        }
        return hash
    }

    private func differenceCount(_ a: Canvas, _ b: Canvas) -> Int {
        var count = 0
        for y in 0..<min(a.height, b.height) {
            for x in 0..<min(a.width, b.width)
            where a.color(atX: x, y: y) != b.color(atX: x, y: y) {
                count += 1
            }
        }
        return count
    }

    @Test("the branch wobble is capped and decays back to calm")
    func swayEnvelope() {
        #expect(CanopyBurst.swayOffset(nil) == 0)
        #expect(abs(CanopyBurst.swayOffset(CanopyShake(age: 0.04))) <= 2)
        #expect(abs(CanopyBurst.swayOffset(CanopyShake(age: 0.2))) <= 2)
        #expect(CanopyBurst.swayOffset(CanopyShake(age: 0.75)) == 0)
        #expect(CanopyBurst.swayOffset(CanopyShake(age: 2)) == 0)
    }

    @Test("a shake adds a visible burst and then disappears")
    func burstLifetime() {
        let calm = render()
        let shaken = render(shake: CanopyShake(age: 0.25, seed: 0xC0FFEE))

        #expect(differenceCount(calm, shaken) > 20)
        #expect(
            fingerprint(render(shake: CanopyShake(age: CanopyShake.maximumAge, seed: 0xC0FFEE)))
                == fingerprint(calm)
        )
    }

    @Test("the burst is reproducible and responds to its seed")
    func burstDeterminism() {
        let a = render(shake: CanopyShake(age: 0.4, seed: 0x1234))
        let b = render(shake: CanopyShake(age: 0.4, seed: 0x1234))
        let c = render(shake: CanopyShake(age: 0.4, seed: 0x5678))

        #expect(fingerprint(a) == fingerprint(b))
        #expect(fingerprint(a) != fingerprint(c))
    }

    @Test("cherry and autumn expose canopy targets; snow and seaside do not")
    func hitRegions() {
        for width in [96, 140, 620, 1000] {
            if let cherry = WorldRenderer.canopyHitRegion(for: .cherryMeadow, width: width) {
                #expect(cherry.lowerBound >= 0)
                #expect(cherry.upperBound < width)
            } else {
                Issue.record("Cherry has no canopy target at width \(width)")
            }

            if let autumn = WorldRenderer.canopyHitRegion(for: .autumnHollow, width: width) {
                #expect(autumn.lowerBound >= 0)
                #expect(autumn.upperBound < width)
            } else {
                Issue.record("Autumn has no canopy target at width \(width)")
            }
        }

        #expect(WorldRenderer.canopyHitRegion(for: .snowfallPines, width: 620) == nil)
        #expect(WorldRenderer.canopyHitRegion(for: .seasideDusk, width: 620) == nil)
        #expect(WorldRenderer.canopyHitRegion(for: .cherryMeadow, width: 0) == nil)
    }

    @Test("a tree shake never overlaps the Escape key region")
    func targetsStayClearOfEscape() {
        for scene in [SceneID.cherryMeadow, .autumnHollow] {
            guard let region = WorldRenderer.canopyHitRegion(for: scene, width: 620) else {
                Issue.record("\(scene.displayName) has no canopy target")
                continue
            }
            #expect(region.lowerBound > WorldRenderer.escapeRegionWidth)
        }
    }

    @Test("the maple burst changes its canopy too")
    func autumnBurst() {
        let calm = render(scene: .autumnHollow, time: 12)
        let shaken = render(
            scene: .autumnHollow,
            shake: CanopyShake(age: 0.25, seed: 0xA07A),
            time: 12
        )
        #expect(differenceCount(calm, shaken) > 20)
    }

    @Test("a shaken tree wakes a sleeping cat and flicks an ear")
    func catNoticesTheTree() {
        var brain = PetBrain(x: 300)
        var remaining = 100.0
        while remaining > 0 {
            brain.tick(deltaTime: min(0.1, remaining), width: 620)
            remaining -= 0.1
        }
        #expect(brain.isAsleep)

        brain.notice(toward: 508)
        #expect(!brain.isAsleep)
        #expect(brain.catPose().earFlick > 0)
        #expect(brain.facing == 1)
    }

    @Test("a walking cat does not turn away from its destination")
    func walkingCatKeepsItsPath() {
        var brain = PetBrain(x: 300)
        brain.walk(to: 200)
        #expect(brain.facing == -1)

        brain.notice(toward: 508)
        #expect(brain.facing == -1)
        #expect(brain.mood == .walking)
    }
}
