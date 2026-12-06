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
    /// True once the Touch Bar delivers raw NSTouch events. Gesture
    /// recognizers are only a fallback so a touch never counts twice.
    private var receivedRawTouches = false

    private(set) var brain: PetBrain
    var showEscapeKey = false {
        didSet { lastTick = ProcessInfo.processInfo.systemUptime }
    }
    var onEscape: (() -> Void)?

    var currentState: PetState {
        PetState(happiness: brain.happiness, totalPets: brain.totalPets, lastSeen: Date())
    }

    init(width: CGFloat = 1000, brain: PetBrain) {
        self.designWidth = width
        self.brain = brain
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

        renderFrame(hour: hour)
    }

    private func renderFrameIfIdle() {
        renderFrame(hour: Self.localHour())
    }

    private func renderFrame(hour: Double) {
        let width = max(1, Int(bounds.width.rounded()))
        let state = SceneState(catX: brain.x, catPose: brain.catPose(), particles: brain.particles)
        let canvas = WorldRenderer.render(
            state: state,
            options: SceneOptions(
                width: width,
                hour: hour,
                time: brain.animationTime,
                showEscapeKey: showEscapeKey,
                escapePressed: escapeFlash > 0
            )
        )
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
        } else {
            interaction = .calling
            brain.walk(to: x)
        }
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
        case .escape, .none:
            break
        }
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
