import Testing
@testable import TouchPetKit

@Suite("PetBrain")
struct PetBrainTests {
    private func advance(
        _ brain: inout PetBrain,
        seconds: Double,
        width: Double = 1000,
        isNight: Bool = false
    ) {
        var remaining = seconds
        while remaining > 0 {
            let step = min(0.1, remaining)
            brain.tick(deltaTime: step, width: width, isNight: isNight)
            remaining -= step
        }
    }

    @Test("the cat starts inside the visible meadow")
    func startPositionClamped() {
        #expect(PetBrain(x: -500, width: 1000).x >= 66)
        #expect(PetBrain(x: 5000, width: 1000).x == 966)
    }

    @Test("tapping the meadow sends the cat there")
    func walkingToDestination() {
        var brain = PetBrain(x: 300)
        brain.walk(to: 400)
        #expect(brain.mood == .walking)
        #expect(brain.facing == 1)

        advance(&brain, seconds: 4)
        #expect(abs(brain.x - 400) < 2)
        #expect(brain.mood == .idle)
    }

    @Test("the cat never leaves the roaming area")
    func boundaries() {
        var brain = PetBrain(x: 300, width: 1000)
        brain.walk(to: 5000)
        advance(&brain, seconds: 16)
        #expect(brain.x == 966)
        advance(&brain, seconds: 30)
        #expect(brain.x >= 66 && brain.x <= 966)
    }

    @Test("petting raises happiness, counts strokes, and spawns hearts")
    func petting() {
        var brain = PetBrain(x: 300, happiness: 0.5)
        brain.pet(toward: 320)

        #expect(brain.mood == .happy)
        #expect(brain.totalPets == 1)
        #expect(abs(brain.happiness - 0.54) < 0.0001)
        #expect(brain.particles.contains { $0.kind == .heart })
        #expect(brain.facing == 1)

        // The stroke cooldown keeps a single tap from counting twice.
        brain.pet(toward: 320)
        #expect(brain.totalPets == 1)

        advance(&brain, seconds: 0.3)
        brain.pet(toward: 280)
        #expect(brain.totalPets == 2)
        #expect(brain.facing == -1)
    }

    @Test("hearts fade away")
    func particleLifetime() {
        var brain = PetBrain()
        brain.pet(toward: 320)
        #expect(!brain.particles.isEmpty)

        advance(&brain, seconds: 2)
        #expect(brain.particles.isEmpty)
    }

    @Test("ignoring the cat makes it sit, then sleep, then dream")
    func inactivityCycle() {
        var brain = PetBrain(x: 300)
        advance(&brain, seconds: 60)
        #expect(brain.mood == .sitting)

        advance(&brain, seconds: 60)
        #expect(brain.mood == .sleeping)

        advance(&brain, seconds: 3)
        #expect(brain.particles.contains { $0.kind == .zzz })
    }

    @Test("night makes the cat sleep much sooner")
    func nightSleepiness() {
        var daytime = PetBrain(x: 300)
        var nighttime = PetBrain(x: 300)
        advance(&daytime, seconds: 60, isNight: false)
        advance(&nighttime, seconds: 60, isNight: true)

        #expect(daytime.mood != .sleeping)
        #expect(nighttime.mood == .sleeping)
    }

    @Test("touching a sleeping cat wakes it up")
    func waking() {
        var brain = PetBrain(x: 300)
        advance(&brain, seconds: 100)
        #expect(brain.mood == .sleeping)

        brain.pet(toward: 300)
        #expect(brain.mood == .happy)
        #expect(!brain.isAsleep)
    }

    @Test("dragging calls the cat toward the finger")
    func following() {
        var brain = PetBrain(x: 300)
        brain.follow(toward: 500)
        #expect(brain.mood == .walking)

        advance(&brain, seconds: 2)
        #expect(abs(brain.x - 500) < 9)

        brain.follow(toward: 501)
        #expect(brain.mood != .walking)
    }

    @Test("a direction change raises a short visual turn and settles")
    func turningPose() {
        var brain = PetBrain(x: 300)
        brain.walk(to: 200)
        #expect(brain.catPose().turn > 0.9)

        advance(&brain, seconds: 0.3)
        #expect(brain.catPose().turn == 0)
    }

    @Test("the cat flicks an ear while it waits")
    func earFlick() {
        var brain = PetBrain(x: 300)
        var sawFlick = false
        for _ in 0..<100 {
            advance(&brain, seconds: 0.1)
            if brain.catPose().earFlick > 0.5 {
                sawFlick = true
                break
            }
        }
        #expect(sawFlick)
    }

    @Test("sitting has a settle frame and a yawn")
    func settleAndYawn() {
        var brain = PetBrain(x: 300)
        var sawSettle = false
        var sawYawn = false
        for _ in 0..<900 {
            advance(&brain, seconds: 0.1)
            let pose = brain.catPose()
            if brain.mood == .sitting, pose.settle > 0.5 {
                sawSettle = true
            }
            if pose.yawning {
                sawYawn = true
            }
            if sawSettle, sawYawn { break }
        }
        #expect(sawSettle)
        #expect(sawYawn)
    }

    @Test("walking kicks up footfall dust")
    func footfallDust() {
        var brain = PetBrain(x: 300)
        brain.walk(to: 600)
        var sawDust = false
        for _ in 0..<60 {
            advance(&brain, seconds: 0.1)
            if brain.particles.contains(where: { $0.kind == .dust }) {
                sawDust = true
                break
            }
        }
        #expect(sawDust)
    }

    @Test("greeting adds hearts and a little happiness")
    func greeting() {
        var brain = PetBrain(happiness: 0.5)
        brain.greet()
        #expect(abs(brain.happiness - 0.55) < 0.0001)
        #expect(brain.particles.filter { $0.kind == .heart }.count >= 3)
    }

    @Test("the same seed and inputs produce the same cat")
    func determinism() {
        var first = PetBrain(x: 300, width: 900, seed: 42)
        var second = PetBrain(x: 300, width: 900, seed: 42)

        for _ in 0..<40 {
            first.tick(deltaTime: 0.1, width: 900)
            second.tick(deltaTime: 0.1, width: 900)
        }

        #expect(first.x == second.x)
        #expect(first.mood == second.mood)
        #expect(first.particles.count == second.particles.count)
    }

    @Test("poses reflect mood and blinking")
    func poses() {
        var brain = PetBrain(x: 300)
        #expect(brain.catPose().eyes == .open)

        brain.pet(toward: 300)
        #expect(brain.catPose().eyes == .happy)

        var sleeper = PetBrain(x: 300)
        advance(&sleeper, seconds: 100)
        #expect(sleeper.catPose().sleeping)
        #expect(sleeper.catPose().eyes == .closed)
    }
}
