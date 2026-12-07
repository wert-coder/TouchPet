import AppKit
import os
import TouchPetKit

/// The Touch Bar stage: owns the pet's brain, renders frames at 30 fps, and
/// translates direct touches into petting, calling, and Escape.
final class StageView: NSView {
    private enum Interaction {
        case none
        case petting
        case calling
        case tree
        case escape
    }

    private let logger = Logger(subsystem: TouchPetInfo.subsystem, category: "stage")
    private let designWidth: CGFloat
    private var widthConstraint: NSLayoutConstraint!
    private var timer: Timer?
    private var lastTick = ProcessInfo.processInfo.systemUptime
    private var interaction: Interaction = .none
    private var escapeFlash: Double = 0
    private var lastEscapeAt: TimeInterval = 0
    private static let switchDuration: TimeInterval = 0.45
    private var previousSelection: WorldSelection?
    private var selectionChangedAt: TimeInterval = 0
    private var captionStart: TimeInterval?
    private var captionText = ""
    private var captionAccent = RGB(hex: 0xFFFFFF)
    /// The canopy shake runs on the brain's animation clock so it freezes with
    /// the scene and stays deterministic in snapshots.
    private var treeShakeStart: Double?
    private var treeShakeSeed: UInt64 = 0x5EED_0000
    private var lastTreeShakeAt: Double = -1
    /// True once the Touch Bar delivers raw NSTouch events. Gesture
    /// recognizers are only a fallback so a touch never counts twice.
    private var receivedRawTouches = false

    private(set) var brain: PetBrain
    private(set) var selection: WorldSelection
    var showEscapeKey = false {
        didSet { lastTick = ProcessInfo.processInfo.systemUptime }
    }
    var onEscape: (() -> Void)?
    var onSelectionChange: (() -> Void)?

    var currentState: PetState {
        PetState(
            happiness: brain.happiness,
            totalPets: brain.totalPets,
            lastSeen: Date(),
            selection: selection
        )
    }

    init(width: CGFloat = 1000, brain: PetBrain, selection: WorldSelection = .default) {
        self.designWidth = width
        self.brain = brain
        self.selection = selection
        super.init(frame: NSRect(x: 0, y: 0, width: width, height: CGFloat(WorldRenderer.barHeight)))

        translatesAutoresizingMaskIntoConstraints = false
        widthConstraint = widthAnchor.constraint(equalToConstant: width)
        widthConstraint.isActive = true

        // Hand the finished image straight to Core Animation. Drawing through
        // NSImage every frame costs noticeably more CPU on the Touch Bar.
        wantsLayer = true
        layer?.contentsGravity = .resize
        layer?.magnificationFilter = .nearest
        layer?.minificationFilter = .nearest
        layer?.isOpaque = true
        layer?.backgroundColor = NSColor.black.cgColor

        // The Touch Bar surface reports touches as direct (not indirect)
        // events. Resting touches are not useful for a 30 pt scene.
        allowedTouchTypes = [.direct]
        wantsRestingTouches = false

        // Some macOS builds deliver direct touches to gesture recognizers but
        // not to the view. Both paths feed the same handlers.
        let click = NSClickGestureRecognizer(target: self, action: #selector(fallbackClick(_:)))
        click.allowedTouchTypes = [.direct]
        addGestureRecognizer(click)

        let pan = NSPanGestureRecognizer(target: self, action: #selector(fallbackPan(_:)))
        pan.allowedTouchTypes = [.direct]
        addGestureRecognizer(pan)

        renderFrameIfIdle()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("StageView is created in code")
    }

    override var intrinsicContentSize: NSSize {
        NSSize(width: designWidth, height: CGFloat(WorldRenderer.barHeight))
    }

    // MARK: - Lifecycle

    func start() {
        guard timer == nil else { return }
        lastTick = ProcessInfo.processInfo.systemUptime
        let timer = Timer(
            timeInterval: 1.0 / 30.0,
            target: self,
            selector: #selector(step),
            userInfo: nil,
            repeats: true
        )
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    func greet() {
        brain.greet()
    }

    /// A pat from the Control Strip paw or the menu bar.
    func pat() {
        brain.pet(toward: brain.x)
    }

    // MARK: - Packs

    func select(scene: SceneID) {
        apply(WorldSelection(scene: scene, character: selection.character))
    }

    func select(character: PetID) {
        apply(WorldSelection(scene: selection.scene, character: character))
    }

    /// Picks any other scene-and-companion pair. It deliberately changes both
    /// so the switch feels like a small surprise, not a re-skin.
    func surprise() {
        let pairs = SceneID.allCases.flatMap { scene in
            PetID.allCases.map { WorldSelection(scene: scene, character: $0) }
        }
        let candidates = pairs.filter { $0 != selection }
        guard let next = candidates.randomElement() else { return }
        apply(next)
    }

    private func apply(_ next: WorldSelection) {
        guard next != selection else { return }
        previousSelection = selection
        selection = next
        treeShakeStart = nil

        let now = ProcessInfo.processInfo.systemUptime
        selectionChangedAt = now
        captionStart = now
        captionText = SceneCaption.text(scene: next.scene, character: next.character)
        captionAccent = SceneCatalog.style(for: next.scene).accent
        onSelectionChange?()
        renderFrame(hour: Self.localHour(), now: now)
    }

    // MARK: - Frame loop

    @objc private func step() {
        let now = ProcessInfo.processInfo.systemUptime
        let delta = min(max(now - lastTick, 0), 0.1)
        lastTick = now

        let hour = Self.localHour()
        let palette = Palette.at(hour: hour)
        brain.tick(
            deltaTime: delta,
            width: Double(max(bounds.width, 1)),
            isNight: palette.nightness > 0.45
        )

        if escapeFlash > 0 {
            escapeFlash = max(0, escapeFlash - delta)
        }

        renderFrame(hour: hour, now: now)
    }

    private func renderFrameIfIdle() {
        renderFrame(hour: Self.localHour())
    }

    private func currentCanopyShake() -> CanopyShake? {
        guard let start = treeShakeStart else { return nil }
        let age = brain.animationTime - start
        guard age >= 0, age < CanopyShake.maximumAge else {
            treeShakeStart = nil
            return nil
        }
        return CanopyShake(age: age, seed: treeShakeSeed)
    }

    private func renderFrame(hour: Double, now: TimeInterval = ProcessInfo.processInfo.systemUptime) {
        let width = max(1, Int(bounds.width.rounded()))
        let state = SceneState(catX: brain.x, catPose: brain.catPose(), particles: brain.particles)
        let options = SceneOptions(
            width: width,
            hour: hour,
            time: brain.animationTime,
            showEscapeKey: showEscapeKey,
            escapePressed: escapeFlash > 0,
            canopyShake: currentCanopyShake()
        )

        var canvas: Canvas
        if let previousSelection {
            let progress = min(
                max((now - selectionChangedAt) / Self.switchDuration, 0),
                1
            )
            let from = WorldRenderer.render(
                state: state,
                options: options,
                selection: previousSelection
            )
            let to = WorldRenderer.render(
                state: state,
                options: options,
                selection: selection
            )
            canvas = Canvas.ditherTransition(from: from, to: to, progress: progress)
            if progress >= 1 {
                self.previousSelection = nil
            }
        } else {
            canvas = WorldRenderer.render(state: state, options: options, selection: selection)
        }

        if let captionStart {
            let elapsed = now - captionStart
            if elapsed >= SceneCaption.duration {
                self.captionStart = nil
            } else {
                SceneCaption.draw(
                    captionText,
                    accent: captionAccent,
                    into: &canvas,
                    elapsed: elapsed,
                    originX: showEscapeKey ? WorldRenderer.escapeRegionWidth + 4 : 6
                )
            }
        }

        layer?.contents = canvas.makeCGImage()
    }

    private static func localHour() -> Double {
        let components = Calendar.current.dateComponents([.hour, .minute], from: Date())
        return Double(components.hour ?? 12) + Double(components.minute ?? 0) / 60
    }

    // MARK: - Touches

    override func touchesBegan(with event: NSEvent) {
        guard let touch = event.touches(matching: .touching, in: self).first else { return }
        receivedRawTouches = true
        guard interaction == .none else { return }
        handleTouchBegan(at: touch.location(in: self))
    }

    override func touchesMoved(with event: NSEvent) {
        guard interaction != .none,
              let touch = event.touches(matching: .touching, in: self).first
        else { return }
        handleTouchMoved(at: touch.location(in: self))
    }

    override func touchesEnded(with event: NSEvent) {
        interaction = .none
    }

    override func touchesCancelled(with event: NSEvent) {
        interaction = .none
    }

    private func handleTouchBegan(at point: CGPoint) {
        let x = Double(point.x)
        logger.debug("Touch began at \(point.x, privacy: .public), cat at \(self.brain.x, privacy: .public)")

        if showEscapeKey, x < Double(WorldRenderer.escapeRegionWidth) {
            guard ProcessInfo.processInfo.systemUptime - lastEscapeAt > 0.4 else { return }
            lastEscapeAt = ProcessInfo.processInfo.systemUptime
            interaction = .escape
            escapeFlash = 0.2
            onEscape?()
            return
        }

        if abs(x - brain.x) <= 18 {
            interaction = .petting
            brain.pet(toward: x)
            return
        }

        if let canopy = canopyRegion, canopy.contains(Int(x)) {
            interaction = .tree
            shakeCanopy(toward: Double(canopy.lowerBound + canopy.upperBound) / 2)
            return
        }

        interaction = .calling
        brain.walk(to: x)
    }

    private func handleTouchMoved(at point: CGPoint) {
        let x = Double(point.x)
        switch interaction {
        case .petting:
            if abs(x - brain.x) <= 22 {
                brain.pet(toward: x)
            } else {
                interaction = .calling
                brain.follow(toward: x)
            }
        case .calling:
            brain.follow(toward: x)
        case .tree:
            guard let canopy = canopyRegion, canopy.contains(Int(x)) else {
                interaction = .none
                return
            }
            shakeCanopy(toward: Double(canopy.lowerBound + canopy.upperBound) / 2)
        case .escape, .none:
            break
        }
    }

    private var canopyRegion: ClosedRange<Int>? {
        WorldRenderer.canopyHitRegion(
            for: selection.scene,
            width: max(1, Int(bounds.width.rounded()))
        )
    }

    /// A drag across the canopy re-triggers at most every 0.28 s. The cat
    /// notices the movement but keeps its current path.
    private func shakeCanopy(toward point: Double) {
        let now = brain.animationTime
        guard now - lastTreeShakeAt >= 0.28 else { return }

        lastTreeShakeAt = now
        treeShakeStart = now
        treeShakeSeed &+= 0x9E37_79B9_7F4A_7C15
        brain.notice(toward: point)
    }

    // MARK: - Gesture fallback

    @objc private func fallbackClick(_ gesture: NSClickGestureRecognizer) {
        guard !receivedRawTouches else { return }
        handleTouchBegan(at: gesture.location(in: self))
        interaction = .none
    }

    @objc private func fallbackPan(_ gesture: NSPanGestureRecognizer) {
        guard !receivedRawTouches else { return }
        let point = gesture.location(in: self)
        switch gesture.state {
        case .began:
            handleTouchBegan(at: point)
        case .changed:
            handleTouchMoved(at: point)
        case .ended, .cancelled, .failed:
            interaction = .none
        default:
            break
        }
    }
}
