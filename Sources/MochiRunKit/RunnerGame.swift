import Foundation
import TouchPetKit

/// Tuning constants for the runner. The numbers are deliberately collected in
/// one place so the game's feel can be adjusted without hunting through the
/// simulation and the renderer.
public enum RunnerTuning {
    public static let groundY = 25
    public static let catX: Double = 86
    public static let catSpriteWidth = 18
    public static let catSpriteHeight = 13

    public static let startSpeed: Double = 110
    public static let maxSpeed: Double = 220
    public static let acceleration: Double = 1.3

    /// A held jump reaches about 12 px in a quarter of a second: enough for the
    /// 13 px sprite to clear the bar with its ears just inside the top edge.
    /// The rise is quick so a tap feels like a snap; the fall is deliberately
    /// slower, which keeps the cat above a triple-rock cluster long enough to
    /// clear it without turning the jump into a float.
    public static let jumpSpeed: Double = 102
    public static let holdGravity: Double = 410
    /// Gravity while the jump is rising but the finger has lifted. Higher than
    /// `holdGravity`, so letting go cuts the arc short.
    public static let releaseGravity: Double = 460
    /// Gravity high in the fall. It is deliberately gentle so the cat hangs at
    /// the top of the jump, keeping the triple-rock timing window open.
    public static let fallGravity: Double = 150
    /// Gravity below `fallHangHeight`; the last few pixels drop quickly, so
    /// the landing still snaps instead of floating all the way down.
    public static let nearGroundGravity: Double = 520
    public static let fallHangHeight: Double = 6
    public static let jumpBufferSeconds: Double = 0.13
    /// Highest `player.y` that keeps the 13 px sprite inside the 30 px bar.
    public static let jumpCeiling: Double = Double(groundY - catSpriteHeight)

    public static let slideSeconds: Double = 0.55
    public static let shieldSeconds: Double = 7
    public static let invulnerableSeconds: Double = 1
    /// Golden fish are deliberately rarer than the shield lasts. At top speed
    /// the shortest gap covers more than seven seconds, so a lucky pickup can
    /// never refresh an active shield forever.
    public static let goldenFishGap: ClosedRange<Double> = 2_600...3_800
    /// The golden fish rides above the run lane, so it must be jumped for.
    public static let goldenFishY = 11

    /// The branch is a true overhang: its hitbox starts high enough that no
    /// jump can clear it, while the gap below stays open for a slide.
    public static let branchTop = 11
    public static let restartGrace: Double = 0.45

    public static let readyScrollSpeed: Double = 12
    public static let readyRunRate: Double = 3.2
}

public enum RunnerPhase: String, Sendable, Equatable {
    case ready
    case running
    case dead
}

public enum RunnerObstacleKind: String, CaseIterable, Sendable, Equatable {
    case rock
    case stump
    case thorn
    case branch

    public var size: RunnerSize {
        switch self {
        case .rock: RunnerSize(width: 10, height: 7)
        case .stump: RunnerSize(width: 9, height: 8)
        case .thorn: RunnerSize(width: 10, height: 8)
        case .branch: RunnerSize(width: 16, height: 5)
        }
    }

    public var isAerial: Bool { self == .branch }

    /// Top row of the obstacle in canvas coordinates. Ground obstacles grow up
    /// from the ground line; the branch hangs at head height so it must be slid
    /// under rather than jumped over.
    public var topRow: Int {
        isAerial ? RunnerTuning.branchTop : RunnerTuning.groundY - size.height
    }
}

public struct RunnerSize: Sendable, Equatable {
    public let width: Int
    public let height: Int

    public init(width: Int, height: Int) {
        self.width = width
        self.height = height
    }
}

public struct RunnerObstacle: Identifiable, Sendable, Equatable {
    public let id: Int
    public let kind: RunnerObstacleKind
    public let worldX: Double
    public var passed = false
    public var broken = false
    /// Smallest vertical clearance while the cat was horizontally overlapping
    /// this obstacle. Used for the near-miss bonus.
    public var closestGap = Double.infinity

    public init(id: Int, kind: RunnerObstacleKind, worldX: Double) {
        self.id = id
        self.kind = kind
        self.worldX = worldX
    }

    public var size: RunnerSize { kind.size }
}

public struct RunnerFish: Identifiable, Sendable, Equatable {
    public let id: Int
    public let worldX: Double
    public let y: Int
    public let golden: Bool

    public init(id: Int, worldX: Double, y: Int, golden: Bool = false) {
        self.id = id
        self.worldX = worldX
        self.y = y
        self.golden = golden
    }

    public static let size = RunnerSize(width: 5, height: 3)
}

public struct RunnerParticle: Sendable, Equatable {
    public enum Kind: Sendable, Equatable {
        case dust
        case sparkle
        case crash
        case shield
    }

    public var x: Double
    public var y: Double
    public var velocityX: Double
    public var velocityY: Double
    public var life: Double
    public let maxLife: Double
    public let kind: Kind
    public let size: Int

    public init(
        x: Double,
        y: Double,
        velocityX: Double,
        velocityY: Double,
        life: Double,
        kind: Kind,
        size: Int = 1
    ) {
        self.x = x
        self.y = y
        self.velocityX = velocityX
        self.velocityY = velocityY
        self.life = life
        self.maxLife = life
        self.kind = kind
        self.size = size
    }
}

public struct RunnerPlayer: Sendable, Equatable {
    /// Height above the ground, in pixels. `0` means the paws touch the ground.
    public var y: Double = 0
    /// Upward velocity. Gravity subtracts from this.
    public var velocity: Double = 0
    public var grounded = true
    public var sliding = false
    public var slideTimer: Double = 0
    public var jumpBuffer: Double = 0
    public var shield: Double = 0
    public var invulnerable: Double = 0
    public var runPhase: Double = 0
    public var squash: Double = 0

    public init() {}

    /// Forgiving collision box, intentionally smaller than the drawn cat.
    /// Sliding swaps height for length: the cat can pass under a branch.
    public func hitbox(catX: Double = RunnerTuning.catX) -> PixelRect {
        let x = Int(catX.rounded())
        let ground = RunnerTuning.groundY
        if sliding {
            return PixelRect(x: x - 6, y: ground - Int(y.rounded()) - 5, width: 13, height: 5)
        }
        return PixelRect(x: x - 4, y: ground - Int(y.rounded()) - 10, width: 10, height: 10)
    }
}

/// The whole simulation. It is a value type with no clock, no AppKit, and no
/// global state, so a run can be replayed exactly in tests and snapshots.
public struct RunnerGame: Sendable {
    public private(set) var phase: RunnerPhase = .ready
    public private(set) var width: Int
    public let seed: UInt64

    /// Continuously increasing camera position. It also moves on the title
    /// screen so the meadow is alive before the first tap.
    public private(set) var scroll: Double = 0
    /// Always-running clock for ambient twinkle, blinking prompts, and fish
    /// bob. It keeps moving while the game is over so the retry prompt breathes.
    public private(set) var animationTime: Double = 0
    /// Distance covered during the current run, used for the score.
    public private(set) var distance: Double = 0
    public private(set) var elapsed: Double = 0
    public private(set) var speed = RunnerTuning.startSpeed
    public private(set) var player = RunnerPlayer()
    public private(set) var obstacles: [RunnerObstacle] = []
    public private(set) var fish: [RunnerFish] = []
    public private(set) var particles: [RunnerParticle] = []
    public private(set) var fishCollected = 0
    public private(set) var goldenFishCollected = 0
    public private(set) var nearMisses = 0
    public private(set) var deathElapsed: Double = 0

    private var jumpHeld = false
    private var slideHeld = false
    private var rng: SplitMix64
    private var fxRng: SplitMix64
    private var nextObstacleID = 1
    private var nextFishID = 1
    private var nextSpawnWorldX: Double = 0
    private var nextGoldenWorldX: Double = 0
    private var dustClock: Double = 0

    public init(width: Int = 620, seed: UInt64 = 0x4D4F_4348_4952_554E) {
        self.width = max(200, width)
        self.seed = seed
        var seedRng = SplitMix64(seed: seed)
        let firstGolden = seedRng.double(in: 900...1_400)
        self.rng = seedRng
        self.fxRng = SplitMix64(seed: seed ^ 0x9E37_79B9_7F4A_7C15)
        self.nextSpawnWorldX = Double(self.width) + 120
        self.nextGoldenWorldX = firstGolden
    }

    // MARK: - Public state

    public var score: Int {
        Int(distance / 7) + fishCollected * 12 + goldenFishCollected * 40 + nearMisses * 25
    }

    public var catX: Double { RunnerTuning.catX }

    public var catRect: PixelRect { player.hitbox(catX: catX) }

    public func screenX(of obstacle: RunnerObstacle) -> Double {
        obstacle.worldX - scroll
    }

    public func screenX(of fish: RunnerFish) -> Double {
        fish.worldX - scroll
    }

    public func rect(for obstacle: RunnerObstacle) -> PixelRect {
        PixelRect(
            x: Int(screenX(of: obstacle).rounded()),
            y: obstacle.kind.topRow,
            width: obstacle.size.width,
            height: obstacle.size.height
        )
    }

    public func rect(for fish: RunnerFish) -> PixelRect {
        PixelRect(
            x: Int(screenX(of: fish).rounded()),
            y: fish.y,
            width: RunnerFish.size.width,
            height: RunnerFish.size.height
        )
    }

    // MARK: - Lifecycle

    public mutating func start() {
        phase = .running
        elapsed = 0
        distance = 0
        speed = RunnerTuning.startSpeed
        player = RunnerPlayer()
        obstacles.removeAll(keepingCapacity: true)
        fish.removeAll(keepingCapacity: true)
        particles.removeAll(keepingCapacity: true)
        fishCollected = 0
        goldenFishCollected = 0
        nearMisses = 0
        deathElapsed = 0
        jumpHeld = false
        slideHeld = false
        dustClock = 0

        nextSpawnWorldX = scroll + catX + 260
        nextGoldenWorldX = scroll + rng.double(in: 900...1_400)
    }

    public mutating func restart() {
        start()
    }

    public mutating func resize(width: Int) {
        let newWidth = max(200, width)
        guard newWidth != self.width else { return }
        self.width = newWidth
        nextSpawnWorldX = max(nextSpawnWorldX, scroll + Double(newWidth) + 40)
    }

    // MARK: - Input

    public mutating func pressJump() {
        jumpHeld = true
        guard phase == .running else { return }
        player.jumpBuffer = RunnerTuning.jumpBufferSeconds
        if player.grounded {
            performJump()
        }
    }

    public mutating func releaseJump() {
        jumpHeld = false
    }

    public mutating func pressSlide() {
        slideHeld = true
        guard phase == .running else { return }
        player.slideTimer = RunnerTuning.slideSeconds
        // A slide request always wins over a queued jump.
        player.jumpBuffer = 0
        if player.grounded {
            player.sliding = true
        } else {
            // Jumping starts on touch-down, so every slide gesture begins as
            // a jump. A swipe is an unambiguous slide command, though: snap
            // back to the ground and slide no matter how high the cat has
            // risen. Otherwise a natural, slightly slower swipe arrives too
            // late and carries the cat into the branch.
            player.y = 0
            player.velocity = 0
            player.grounded = true
            player.sliding = true
            player.squash = 1
            spawnLandingDust()
        }
    }

    public mutating func releaseSlide() {
        slideHeld = false
    }

    // MARK: - Update

    public mutating func update(deltaTime: Double) {
        let delta = min(max(deltaTime, 0), 0.1)
        guard delta > 0 else { return }

        // Advance in fixed 60 Hz slices. The render loop only draws at 30 fps,
        // but the simulation stays frame-rate independent, so a jump reaches
        // the same height and a collision lands on the same pixel whether the
        // caller is the Touch Bar or a test.
        let step = 1.0 / 60.0
        var remaining = delta
        while remaining > 0.000_001 {
            let slice = min(step, remaining)
            updateStep(slice)
            remaining -= slice
        }
    }

    private mutating func updateStep(_ delta: Double) {
        animationTime += delta

        switch phase {
        case .ready:
            scroll += RunnerTuning.readyScrollSpeed * delta
            player.runPhase = (player.runPhase + delta * RunnerTuning.readyRunRate)
                .truncatingRemainder(dividingBy: 1)
            updateParticles(delta)

        case .running:
            updateRunning(delta)

        case .dead:
            deathElapsed += delta
            updateParticles(delta)
        }
    }

    private mutating func updateRunning(_ delta: Double) {
        elapsed += delta
        speed = min(
            RunnerTuning.maxSpeed,
            RunnerTuning.startSpeed + elapsed * RunnerTuning.acceleration
        )
        distance += speed * delta
        scroll += speed * delta

        player.runPhase = (
            player.runPhase
                + delta * (3.4 + speed / 55)
        ).truncatingRemainder(dividingBy: 1)

        player.jumpBuffer = max(0, player.jumpBuffer - delta)
        player.squash = max(0, player.squash - delta * 4)
        player.invulnerable = max(0, player.invulnerable - delta)
        player.shield = max(0, player.shield - delta)

        updatePlayer(delta)
        spawnIfNeeded()
        updateObstacles()
        collectFish()
        updateParticles(delta)
        updateDust(delta)
    }

    private mutating func updatePlayer(_ delta: Double) {
        if player.grounded {
            player.y = 0
            if slideHeld || player.slideTimer > 0 {
                player.sliding = true
            }
            if player.slideTimer > 0 {
                player.slideTimer = max(0, player.slideTimer - delta)
            }
            if !slideHeld && player.slideTimer <= 0 {
                player.sliding = false
            }
            if player.jumpBuffer > 0 {
                performJump()
            }
            return
        }

        player.sliding = false
        let gravity: Double
        if player.velocity > 0 {
            gravity = jumpHeld ? RunnerTuning.holdGravity : RunnerTuning.releaseGravity
        } else if player.y > RunnerTuning.fallHangHeight {
            gravity = RunnerTuning.fallGravity
        } else {
            gravity = RunnerTuning.nearGroundGravity
        }
        player.velocity -= gravity * delta
        player.y += player.velocity * delta

        if player.y >= RunnerTuning.jumpCeiling {
            player.y = RunnerTuning.jumpCeiling
            if player.velocity > 0 {
                player.velocity = 0
            }
        }

        if player.y <= 0 {
            player.y = 0
            player.velocity = 0
            player.grounded = true
            player.squash = 1
            if slideHeld || player.slideTimer > 0 {
                player.sliding = true
            }
            spawnLandingDust()
            if player.jumpBuffer > 0 {
                performJump()
            }
        }
    }

    private mutating func performJump() {
        guard phase == .running, player.grounded else { return }
        player.grounded = false
        player.sliding = false
        player.slideTimer = 0
        player.y = 0.01
        player.velocity = RunnerTuning.jumpSpeed
        player.jumpBuffer = 0
        player.squash = 0
        spawnDust(atX: catX - 6, count: 2)
    }

    // MARK: - Spawning

    private enum Pattern {
        case rock
        case stump
        case thorn
        case doubleRock
        case tripleRock
        case branch
        case rockThenBranch
        case branchWithFish
        case breather
    }

    private mutating func spawnIfNeeded() {
        let horizon = scroll + Double(width) + 28
        if nextSpawnWorldX < scroll - 40 {
            nextSpawnWorldX = horizon
        }

        var guardCount = 0
        while nextSpawnWorldX < horizon && guardCount < 3 {
            spawnPattern(at: nextSpawnWorldX)
            guardCount += 1
        }
    }

    private mutating func spawnPattern(at spawnX: Double) {
        let pattern = choosePattern()
        var cursor = spawnX
        var maxX = spawnX

        switch pattern {
        case .rock:
            addObstacle(.rock, at: cursor)
            maxX = cursor + Double(RunnerObstacleKind.rock.size.width)

        case .stump:
            addObstacle(.stump, at: cursor)
            maxX = cursor + Double(RunnerObstacleKind.stump.size.width)

        case .thorn:
            addObstacle(.thorn, at: cursor)
            maxX = cursor + Double(RunnerObstacleKind.thorn.size.width)

        case .doubleRock:
            addObstacle(.rock, at: cursor)
            cursor += max(16, speed * 0.16)
            addObstacle(.rock, at: cursor)
            maxX = cursor + Double(RunnerObstacleKind.rock.size.width)

        case .tripleRock:
            let spacing = max(13, speed * 0.11)
            for index in 0..<3 {
                addObstacle(.rock, at: cursor + Double(index) * spacing)
            }
            maxX = cursor + 2 * spacing
                + Double(RunnerObstacleKind.rock.size.width)

        case .branch:
            addObstacle(.branch, at: cursor)
            maxX = cursor + Double(RunnerObstacleKind.branch.size.width)

        case .rockThenBranch:
            addObstacle(.rock, at: cursor)
            cursor += max(60, speed * 0.78)
            addObstacle(.branch, at: cursor)
            maxX = cursor + Double(RunnerObstacleKind.branch.size.width)

        case .branchWithFish:
            addObstacle(.branch, at: cursor)
            addFish(worldX: cursor + 3, y: 19)
            addFish(worldX: cursor + 10, y: 19)
            maxX = cursor + Double(RunnerObstacleKind.branch.size.width)

        case .breather:
            maxX = cursor
        }

        var trailEnd = maxX
        if pattern != .breather, rng.unitDouble() < 0.64 {
            let count = rng.int(in: 3...5)
            trailEnd = addFishTrail(startX: maxX + 13, count: count)
        }

        if scroll + Double(width) > nextGoldenWorldX, pattern != .breather {
            let goldenX = maxX + 34
            addFish(worldX: goldenX, y: RunnerTuning.goldenFishY, golden: true)
            trailEnd = max(trailEnd, goldenX + 39)
            // Anchor the cooldown to the fish itself, not the camera, so the
            // gap cannot shrink when a pattern extends far ahead of the bar.
            nextGoldenWorldX = goldenX + rng.double(in: RunnerTuning.goldenFishGap)
        }

        let difficulty = min(1, elapsed / 70)
        let gapSeconds = rng.double(in: 1.0...1.62) - difficulty * 0.13
        nextSpawnWorldX = max(trailEnd, maxX) + speed * max(0.8, gapSeconds) + 16
    }

    private mutating func choosePattern() -> Pattern {
        let roll = rng.int(in: 0...99)

        if elapsed < 8 {
            return roll < 62 ? .rock : .stump
        }
        if elapsed < 18 {
            if roll < 38 { return .rock }
            if roll < 58 { return .stump }
            if roll < 78 { return .doubleRock }
            if roll < 90 { return .tripleRock }
            return .breather
        }
        if elapsed < 32 {
            if roll < 22 { return .rock }
            if roll < 34 { return .stump }
            if roll < 48 { return .doubleRock }
            if roll < 60 { return .tripleRock }
            if roll < 78 { return .branch }
            if roll < 90 { return .branchWithFish }
            return .breather
        }
        if elapsed < 50 {
            if roll < 15 { return .rock }
            if roll < 26 { return .stump }
            if roll < 37 { return .thorn }
            if roll < 49 { return .doubleRock }
            if roll < 60 { return .tripleRock }
            if roll < 73 { return .branch }
            if roll < 87 { return .rockThenBranch }
            if roll < 95 { return .branchWithFish }
            return .breather
        }

        if roll < 12 { return .rock }
        if roll < 22 { return .stump }
        if roll < 33 { return .thorn }
        if roll < 44 { return .doubleRock }
        if roll < 54 { return .tripleRock }
        if roll < 67 { return .branch }
        if roll < 82 { return .rockThenBranch }
        if roll < 94 { return .branchWithFish }
        return .breather
    }

    private mutating func addObstacle(_ kind: RunnerObstacleKind, at worldX: Double) {
        obstacles.append(
            RunnerObstacle(id: nextObstacleID, kind: kind, worldX: worldX)
        )
        nextObstacleID += 1
    }

    @discardableResult
    private mutating func addFishTrail(startX: Double, count: Int) -> Double {
        let spacing = 11.0
        for index in 0..<count {
            let t = count <= 1 ? 0 : Double(index) / Double(count - 1)
            let arc = sin(t * .pi)
            let y = Int((18 - arc * 6).rounded())
            addFish(worldX: startX + Double(index) * spacing, y: y)
        }
        return startX + Double(max(0, count - 1)) * spacing + 7
    }

    private mutating func addFish(worldX: Double, y: Int, golden: Bool = false) {
        fish.append(
            RunnerFish(
                id: nextFishID,
                worldX: worldX,
                y: min(20, max(9, y)),
                golden: golden
            )
        )
        nextFishID += 1
    }

    // MARK: - Test hooks

    /// Place an obstacle a fixed number of pixels to the right of the cat.
    /// Internal so unit tests can exercise collision and slide geometry without
    /// waiting for the random spawner.
    mutating func insertObstacleForTesting(
        _ kind: RunnerObstacleKind,
        screenOffset: Double
    ) {
        placeObstacle(kind, screenOffset: screenOffset)
    }

    mutating func insertFishForTesting(
        y: Int,
        screenOffset: Double,
        golden: Bool = false
    ) {
        placeFish(y: y, screenOffset: screenOffset, golden: golden)
    }

    /// Records the spawn stream without letting the cat crash into it. Used
    /// only to measure spawn spacing over a long course.
    mutating func removeObstaclesForTesting() {
        obstacles.removeAll(keepingCapacity: true)
    }

    /// Manual placement for the snapshot tool, demos, and tests. The normal
    /// course is always built by the spawner; this only removes the timing
    /// luck from a composed scene.
    public mutating func placeObstacle(
        _ kind: RunnerObstacleKind,
        screenOffset: Double
    ) {
        addObstacle(kind, at: scroll + catX + screenOffset)
    }

    public mutating func placeFish(
        y: Int,
        screenOffset: Double,
        golden: Bool = false
    ) {
        addFish(worldX: scroll + catX + screenOffset, y: y, golden: golden)
    }

    /// Place a ready-made fish arc, the same shape the spawner uses. This lets
    /// snapshots and demos show a trail without relying on a lucky seed.
    public mutating func placeFishTrail(count: Int, screenOffset: Double) {
        guard count > 0 else { return }
        addFishTrail(startX: scroll + catX + screenOffset, count: count)
    }

    // MARK: - Collisions and scoring

    private mutating func updateObstacles() {
        let cat = catRect

        for index in obstacles.indices {
            guard !obstacles[index].broken else { continue }
            let obstacleRect = rect(for: obstacles[index])

            if obstacleRect.maxX < cat.x {
                if !obstacles[index].passed {
                    obstacles[index].passed = true
                    if obstacles[index].closestGap <= 2 {
                        awardNearMiss()
                    }
                }
                continue
            }

            if intersects(obstacleRect, cat) {
                handleHit(at: index)
                if phase == .dead { break }
            } else if !obstacles[index].kind.isAerial,
                      obstacleRect.x < cat.maxX,
                      obstacleRect.maxX > cat.x {
                // Sliding under a branch is mandatory, not a risky flourish.
                // Only a tight ground-obstacle jump earns the bonus.
                let gap = verticalGap(obstacleRect, cat)
                obstacles[index].closestGap = min(obstacles[index].closestGap, gap)
            }
        }

        let cutoff = scroll - 24
        obstacles.removeAll { obstacle in
            obstacle.broken || obstacle.worldX + Double(obstacle.size.width) < cutoff
        }
        fish.removeAll { fish in
            fish.worldX + Double(RunnerFish.size.width) < cutoff
        }
    }

    private mutating func handleHit(at index: Int) {
        guard player.invulnerable <= 0 else { return }

        if player.shield > 0 {
            player.shield = 0
            player.invulnerable = RunnerTuning.invulnerableSeconds
            obstacles[index].broken = true
            spawnBurst(kind: .shield, atX: catX + 2, y: Double(RunnerTuning.groundY - 8), count: 7)
            return
        }

        phase = .dead
        deathElapsed = 0
        player.sliding = false
        player.velocity = 0
        spawnBurst(kind: .crash, atX: catX + 2, y: Double(RunnerTuning.groundY - 7), count: 9)
    }

    private mutating func awardNearMiss() {
        nearMisses += 1
        spawnBurst(kind: .sparkle, atX: catX + 8, y: Double(RunnerTuning.groundY - 12), count: 4)
    }

    private mutating func collectFish() {
        let cat = catRect
        let collect = PixelRect(
            x: cat.x - 1,
            y: cat.y - 1,
            width: cat.width + 2,
            height: cat.height + 2
        )

        for index in fish.indices.reversed() {
            guard intersects(rect(for: fish[index]), collect) else { continue }
            let picked = fish.remove(at: index)
            if picked.golden {
                goldenFishCollected += 1
                if player.shield <= 0 {
                    player.shield = RunnerTuning.shieldSeconds
                    spawnBurst(
                        kind: .shield,
                        atX: screenX(of: picked) + 2,
                        y: Double(picked.y + 1),
                        count: 8
                    )
                } else {
                    // Already shielded: the fish still scores, but it cannot
                    // extend the timer and turn the shield into permanent
                    // invincibility.
                    spawnBurst(
                        kind: .sparkle,
                        atX: screenX(of: picked) + 2,
                        y: Double(picked.y + 1),
                        count: 4
                    )
                }
            } else {
                fishCollected += 1
                spawnBurst(
                    kind: .sparkle,
                    atX: screenX(of: picked) + 2,
                    y: Double(picked.y + 1),
                    count: 4
                )
            }
        }
    }

    // MARK: - Particles

    private mutating func updateDust(_ delta: Double) {
        guard player.grounded else {
            dustClock = 0
            return
        }

        dustClock -= delta
        if dustClock <= 0 {
            let x = catX - (player.sliding ? 10 : 5)
            spawnDust(atX: x, count: player.sliding ? 2 : 1)
            dustClock = player.sliding ? 0.07 : 0.13
        }
    }

    private mutating func spawnDust(atX x: Double, count: Int) {
        for _ in 0..<count {
            guard particles.count < 90 else { return }
            particles.append(
                RunnerParticle(
                    x: x + fxRng.double(in: -2...2),
                    y: Double(RunnerTuning.groundY) - 1,
                    velocityX: fxRng.double(in: -26 ... -8),
                    velocityY: fxRng.double(in: -26 ... -8),
                    life: fxRng.double(in: 0.22...0.42),
                    kind: .dust
                )
            )
        }
    }

    private mutating func spawnLandingDust() {
        spawnDust(atX: catX - 5, count: 5)
        spawnDust(atX: catX + 5, count: 3)
    }

    private mutating func spawnBurst(kind: RunnerParticle.Kind, atX x: Double, y: Double, count: Int) {
        for _ in 0..<count {
            guard particles.count < 90 else { return }
            let spread = kind == .crash ? 60.0 : 32.0
            particles.append(
                RunnerParticle(
                    x: x,
                    y: y,
                    velocityX: fxRng.double(in: -spread...spread),
                    velocityY: fxRng.double(in: -55 ... -8),
                    life: fxRng.double(in: 0.35...0.7),
                    kind: kind,
                    size: kind == .crash ? 2 : 1
                )
            )
        }
    }

    private mutating func updateParticles(_ delta: Double) {
        for index in particles.indices {
            particles[index].x += particles[index].velocityX * delta
            particles[index].y += particles[index].velocityY * delta
            particles[index].velocityY += 110 * delta
            particles[index].life -= delta
        }
        particles.removeAll { $0.life <= 0 }
    }

    // MARK: - Geometry helpers

    private func intersects(_ a: PixelRect, _ b: PixelRect) -> Bool {
        a.x < b.maxX && a.maxX > b.x && a.y < b.maxY && a.maxY > b.y
    }

    private func verticalGap(_ a: PixelRect, _ b: PixelRect) -> Double {
        if a.maxY <= b.y { return Double(b.y - a.maxY) }
        if b.maxY <= a.y { return Double(a.y - b.maxY) }
        return 0
    }
}
