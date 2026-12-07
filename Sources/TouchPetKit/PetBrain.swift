import Foundation

/// The cat's mind: wandering, chasing, petting, sitting, sleeping, and the
/// particles those moments produce. Pure state plus a tick function so the
/// whole thing runs in unit tests without a Touch Bar.
public struct PetBrain: Sendable {
    public enum Mood: Equatable, Sendable {
        case idle
        case walking
        case sitting
        case sleeping
        case happy
    }

    public private(set) var x: Double
    public private(set) var mood: Mood = .idle
    public private(set) var facing: Int = 1
    public private(set) var walkPhase: Double = 0
    public private(set) var happiness: Double
    public private(set) var totalPets: Int
    public private(set) var particles: [Particle] = []
    public private(set) var animationTime: Double = 0

    private var width: Double
    private var targetX: Double?
    private var speed: Double = 0
    private var targetSpeed: Double = 0
    private var acceleration: Double = 260
    private var sinceInteraction: Double = 0
    private var wanderCountdown: Double
    private var blinkCountdown: Double = 0
    private var blinkRemaining: Double = 0
    private var happyRemaining: Double = 0
    private var zzzCountdown: Double = 0
    private var petCooldown: Double = 0
    private var turnRemaining: Double = 0
    private var earFlickCountdown: Double = 3
    private var earFlickRemaining: Double = 0
    private var yawnCountdown: Double = 0
    private var yawnRemaining: Double = 0
    private var settleRemaining: Double = 0
    private var previousWalkPhase: Double = 0
    private var rng: SplitMix64

    // Keep clear of the escape key on the left and the rounded ends of the
    // app region on the right. The stage is sized to the visible area, so the
    // right margin only needs to fit half a cat plus a little air.
    private static let leftMargin = 70.0
    private static let rightReserve = 34.0
    private static let maximumParticles = 48
    private static let maximumTick: Double = 0.25
    private static let turnDuration: Double = 0.18
    private static let earFlickDuration: Double = 0.24
    private static let yawnDuration: Double = 0.9
    private static let settleDuration: Double = 0.22

    public init(
        x: Double = 320,
        width: Double = 1000,
        happiness: Double = 0.6,
        totalPets: Int = 0,
        seed: UInt64 = 0x70C4_9E77_0BAD_F00D
    ) {
        self.width = max(200, width)
        self.happiness = min(max(happiness, 0), 1)
        self.totalPets = max(0, totalPets)
        self.rng = SplitMix64(seed: seed)
        self.x = min(max(x, Self.leftMargin), Self.rightEdge(for: self.width))
        self.wanderCountdown = 3
    }

    // MARK: - Queries

    public var isAsleep: Bool { mood == .sleeping }

    public var isBlinking: Bool { blinkRemaining > 0 }

    public var happinessPercent: Int { Int((happiness * 100).rounded()) }

    public func catPose() -> CatPose {
        var pose = CatPose()
        pose.facing = facing
        pose.walkPhase = walkPhase
        let walking = mood == .walking
        let swaySpeed = walking ? 2.6 : 1.5
        let swayAmount = walking ? 1.4 : 1.1
        pose.tailSway = sin(animationTime * swaySpeed + x * 0.015) * swayAmount
        pose.turn = turnRemaining / Self.turnDuration
        pose.running = speed > 80
        pose.earFlick = earFlickRemaining / Self.earFlickDuration
        pose.yawning = yawnRemaining > 0
        pose.settle = min(1, settleRemaining / Self.settleDuration)

        switch mood {
        case .sleeping:
            pose.sleeping = true
            pose.eyes = .closed
        case .sitting:
            pose.sitting = true
            pose.eyes = isBlinking ? .blink : .open
        case .walking:
            pose.moving = true
            pose.eyes = isBlinking ? .blink : .open
        case .happy:
            pose.eyes = .happy
        case .idle:
            pose.eyes = isBlinking ? .blink : .open
        }
        return pose
    }

    // MARK: - Simulation

    public mutating func tick(deltaTime: Double, width: Double, isNight: Bool = false) {
        let dt = min(max(deltaTime, 0), Self.maximumTick)
        animationTime += dt
        self.width = max(200, width)
        x = min(max(x, Self.leftMargin), Self.rightEdge(for: self.width))

        sinceInteraction += dt
        petCooldown = max(0, petCooldown - dt)
        turnRemaining = max(0, turnRemaining - dt)
        earFlickRemaining = max(0, earFlickRemaining - dt)
        yawnRemaining = max(0, yawnRemaining - dt)
        settleRemaining = max(0, settleRemaining - dt)

        updateBlink(deltaTime: dt)
        updateEarFlick(deltaTime: dt)
        updateWalk(deltaTime: dt)
        updateMood(deltaTime: dt, isNight: isNight)
        updateIdleDetails(deltaTime: dt)
        updateParticles(deltaTime: dt)
        updateSleepParticles(deltaTime: dt)
    }

    private mutating func updateBlink(deltaTime: Double) {
        blinkCountdown -= deltaTime
        if blinkCountdown <= 0 {
            blinkRemaining = 0.12
            blinkCountdown = rng.double(in: 2.4...5.6)
        }
        blinkRemaining = max(0, blinkRemaining - deltaTime)
    }

    private mutating func updateEarFlick(deltaTime: Double) {
        guard mood != .sleeping else { return }
        earFlickCountdown -= deltaTime
        if earFlickCountdown <= 0 {
            earFlickRemaining = Self.earFlickDuration
            earFlickCountdown = rng.double(in: 3...8)
        }
    }

    private mutating func updateWalk(deltaTime: Double) {
        guard let target = targetX else {
            speed = 0
            return
        }
        let delta = target - x
        let distance = abs(delta)
        if distance <= 1.5 {
            x = target
            targetX = nil
            speed = 0
            mood = happyRemaining > 0 ? .happy : .idle
            return
        }

        setFacing(delta > 0 ? 1 : -1)
        mood = .walking

        // Ease into a trot, then bleed speed off as the target gets close.
        // Without this the cat snapped from standstill to full speed, which
        // read as teleporting on a 30 pt tall bar.
        let brakingDistance = speed * speed / (2 * acceleration)
        let desired = distance < brakingDistance + 6
            ? min(targetSpeed, max(8, distance * 4))
            : targetSpeed
        let rate = desired > speed ? acceleration : acceleration * 1.8
        speed += min(max(desired - speed, -rate * deltaTime), rate * deltaTime)

        let step = min(distance, max(speed, 6) * deltaTime)
        x += delta > 0 ? step : -step

        // A longer stride at higher speed keeps the paws from paddling.
        let stride = 26 + min(24, speed * 0.12)
        let previousPhase = previousWalkPhase
        walkPhase = (walkPhase + step / stride).truncatingRemainder(dividingBy: 1)

        // Two footfalls per stride: one at the half, one on the wrap. Dust is
        // short-lived and capped by the shared particle budget.
        let crossedHalf = previousPhase < 0.5 && walkPhase >= 0.5
        let wrapped = walkPhase < previousPhase
        if crossedHalf || wrapped {
            spawnDust()
        }
        previousWalkPhase = walkPhase
    }

    private mutating func updateMood(deltaTime: Double, isNight: Bool) {
        if happyRemaining > 0 {
            happyRemaining -= deltaTime
            if happyRemaining <= 0 {
                mood = .idle
                wanderCountdown = rng.double(in: 2...5)
            }
            return
        }

        if mood == .sleeping {
            return
        }

        let sitAfter = isNight ? 8.0 : 22.0
        let sleepAfter = isNight ? 35.0 : 80.0

        if targetX == nil {
            if sinceInteraction >= sleepAfter {
                enterSleep()
                return
            }
            if sinceInteraction >= sitAfter, mood == .idle {
                mood = .sitting
                settleRemaining = Self.settleDuration
                yawnCountdown = rng.double(in: 5...9)
                spawnDust()
            }
        }

        if mood == .idle, targetX == nil {
            wanderCountdown -= deltaTime
            if wanderCountdown <= 0 {
                let distance = rng.double(in: 40...160)
                let direction = rng.unitDouble() < 0.5 ? -1.0 : 1.0
                startWalk(to: x + distance * direction, speed: rng.double(in: 20...30))
                wanderCountdown = rng.double(in: 4...9)
            }
        }
    }

    private mutating func updateIdleDetails(deltaTime: Double) {
        guard mood == .sitting else { return }
        guard yawnRemaining == 0 else { return }
        yawnCountdown -= deltaTime
        if yawnCountdown <= 0 {
            yawnRemaining = Self.yawnDuration
            yawnCountdown = rng.double(in: 14...22)
        }
    }

    private mutating func updateParticles(deltaTime: Double) {
        guard !particles.isEmpty else { return }
        for index in particles.indices {
            particles[index].advance(by: deltaTime)
        }
        particles.removeAll { !$0.isAlive }
    }

    private mutating func updateSleepParticles(deltaTime: Double) {
        guard mood == .sleeping else {
            zzzCountdown = 0
            return
        }
        zzzCountdown -= deltaTime
        if zzzCountdown <= 0 {
            zzzCountdown = rng.double(in: 1.8...3.0)
            append(
                Particle(
                    kind: .zzz,
                    x: x + 9,
                    y: 11,
                    velocityX: 3.5,
                    velocityY: -3,
                    lifetime: 2.4,
                    phase: rng.double(in: 0...6.283)
                )
            )
        }
    }

    // MARK: - Interaction

    /// The user stroked the cat. Cooldown keeps a drag from becoming a
    /// firehose of hearts while still letting repeated strokes count.
    public mutating func pet(toward touchX: Double) {
        wake()
        sinceInteraction = 0
        setFacing(touchX >= x ? 1 : -1)
        mood = .happy
        happyRemaining = 1.2

        guard petCooldown <= 0 else { return }
        petCooldown = 0.24
        happiness = min(1, happiness + 0.04)
        totalPets += 1
        spawnHearts(count: 2)
    }

    /// The user tapped the meadow: trot over at a relaxed pace.
    public mutating func walk(to destination: Double) {
        wake()
        sinceInteraction = 0
        startWalk(to: destination, speed: 46)
    }

    /// The user is dragging a finger: chase it quickly but stop short so the
    /// cat does not hide under the fingertip.
    public mutating func follow(toward position: Double) {
        wake()
        sinceInteraction = 0
        let destination = clampX(position)
        if abs(destination - x) < 8 {
            // Close enough: keep the point as a brake target so the cat
            // settles instead of stopping dead at full chase speed.
            targetX = destination
            targetSpeed = 0
            acceleration = 720
            return
        }
        targetX = destination
        setFacing(destination >= x ? 1 : -1)
        targetSpeed = 150
        acceleration = 720
        mood = .walking
    }

    /// Something moved nearby, such as a shaken tree. The cat wakes and flicks
    /// an ear, and turns toward the sound if it is not already walking.
    /// Deliberately does not change its destination: a shake should not
    /// hijack a call or a chase.
    public mutating func notice(toward point: Double) {
        wake()
        sinceInteraction = 0
        earFlickRemaining = Self.earFlickDuration
        if mood != .walking {
            setFacing(point >= x ? 1 : -1)
        }
    }

    /// Called when the user returns after a long absence.
    public mutating func greet() {
        happiness = min(1, happiness + 0.05)
        spawnHearts(count: 3)
    }

    // MARK: - Internals

    private mutating func enterSleep() {
        targetX = nil
        mood = .sleeping
        zzzCountdown = 0.5
        walkPhase = 0
    }

    private mutating func wake() {
        guard mood == .sleeping else { return }
        mood = .idle
        zzzCountdown = 0
        wanderCountdown = rng.double(in: 2...5)
    }

    private mutating func startWalk(to destination: Double, speed: Double) {
        let clamped = clampX(destination)
        guard abs(clamped - x) > 2 else {
            targetX = nil
            mood = .idle
            return
        }
        targetX = clamped
        targetSpeed = speed
        acceleration = speed > 80 ? 720 : 260
        setFacing(clamped >= x ? 1 : -1)
        mood = .walking
    }

    private mutating func spawnDust() {
        let footX = x - Double(facing) * 16
        append(
            Particle(
                kind: .dust,
                x: footX + rng.double(in: -2...2),
                y: 25,
                velocityX: -Double(facing) * rng.double(in: 2...6),
                velocityY: rng.double(in: -4...(-1)),
                lifetime: 0.42,
                phase: rng.double(in: 0...6.283)
            )
        )
    }

    private mutating func spawnHearts(count: Int) {
        for _ in 0..<count {
            append(
                Particle(
                    kind: .heart,
                    x: x + rng.double(in: -10...10),
                    y: 10 + rng.double(in: 0...4),
                    velocityX: rng.double(in: -2...2),
                    velocityY: rng.double(in: -10...(-6)),
                    lifetime: 1.5,
                    phase: rng.double(in: 0...6.283)
                )
            )
        }
    }

    private mutating func append(_ particle: Particle) {
        particles.append(particle)
        if particles.count > Self.maximumParticles {
            particles.removeFirst(particles.count - Self.maximumParticles)
        }
    }

    private mutating func setFacing(_ direction: Int) {
        let next = direction >= 0 ? 1 : -1
        if next != facing {
            turnRemaining = Self.turnDuration
        }
        facing = next
    }

    private func clampX(_ value: Double) -> Double {
        min(max(value, Self.leftMargin), Self.rightEdge(for: width))
    }

    private static func rightEdge(for width: Double) -> Double {
        max(leftMargin + 1, width - rightReserve)
    }
}
