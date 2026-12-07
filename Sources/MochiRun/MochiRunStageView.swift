import AppKit
import MochiRunKit
import os

/// The game stage on the Touch Bar. It owns the 30 fps loop and translates
/// direct touches into jump, slide, start, and retry.
final class MochiRunStageView: NSView {
    private let logger = Logger(subsystem: MochiRunInfo.subsystem, category: "stage")
    private let designWidth: CGFloat
    private var widthConstraint: NSLayoutConstraint!
    private var timer: Timer?
    private var lastTick = ProcessInfo.processInfo.systemUptime
    private var game: RunnerGame
    private var lastPhase: RunnerPhase = .ready
    private var bestCommitted = false
    private var didWinRun = false

    /// A tap jumps only after this short grace period. That gives a downward
    /// swipe time to win the gesture on a strip that is just 30 px tall.
    private static let tapGrace: TimeInterval = 0.05
    private var pendingJumpAt: TimeInterval?
    private var touchStartY: CGFloat = 0
    private var touchActive = false
    private var swipedDown = false
    private var receivedRawTouches = false

    var bestScore: Int
    var onBestScore: ((Int) -> Void)?

    init(width: CGFloat = 620, best: Int = 0) {
        designWidth = width
        bestScore = max(0, best)
        game = RunnerGame(width: Int(width.rounded()), seed: 0x4D4F_4348_49)
        super.init(frame: NSRect(x: 0, y: 0, width: width, height: 30))

        translatesAutoresizingMaskIntoConstraints = false
        widthConstraint = widthAnchor.constraint(equalToConstant: width)
        widthConstraint.isActive = true

        wantsLayer = true
        layer?.contentsGravity = .resize
        layer?.magnificationFilter = .nearest
        layer?.minificationFilter = .nearest
        layer?.isOpaque = true
        layer?.backgroundColor = NSColor.black.cgColor

        allowedTouchTypes = [.direct]
        wantsRestingTouches = false

        let click = NSClickGestureRecognizer(target: self, action: #selector(fallbackClick(_:)))
        click.allowedTouchTypes = [.direct]
        addGestureRecognizer(click)

        let pan = NSPanGestureRecognizer(target: self, action: #selector(fallbackPan(_:)))
        pan.allowedTouchTypes = [.direct]
        addGestureRecognizer(pan)

        renderFrame()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("MochiRunStageView is created in code")
    }

    override var intrinsicContentSize: NSSize {
        NSSize(width: designWidth, height: 30)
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
        game.releaseJump()
        game.releaseSlide()
        pendingJumpAt = nil
        touchActive = false
    }

    func newRun() {
        game.restart()
        lastPhase = .running
        bestCommitted = false
        didWinRun = false
        pendingJumpAt = nil
        touchActive = false
        swipedDown = false
        lastTick = ProcessInfo.processInfo.systemUptime
    }

    /// Clears the visible best immediately, including a "new best!" title that
    /// is still on screen after the menu reset.
    func clearBestScore() {
        bestScore = 0
        didWinRun = false
        renderFrame()
    }

    var currentScore: Int { game.score }
    var phase: RunnerPhase { game.phase }

    // MARK: - Frame loop

    @objc private func step() {
        let now = ProcessInfo.processInfo.systemUptime
        let delta = min(max(now - lastTick, 0), 0.1)
        lastTick = now

        if let pendingJumpAt, now >= pendingJumpAt {
            self.pendingJumpAt = nil
            if !swipedDown, game.phase == .running {
                game.pressJump()
            }
        }

        game.update(deltaTime: delta)

        if game.phase == .dead, lastPhase != .dead {
            commitBestIfNeeded()
        }
        lastPhase = game.phase

        renderFrame()
    }

    private func commitBestIfNeeded() {
        guard !bestCommitted else { return }
        bestCommitted = true
        guard game.score > bestScore else { return }
        bestScore = game.score
        didWinRun = true
        onBestScore?(bestScore)
    }

    private func renderFrame() {
        let width = max(220, Int(bounds.width.rounded()))
        game.resize(width: width)
        let canvas = RunnerRenderer.render(
            game: game,
            width: width,
            hour: Self.localHour(),
            time: game.animationTime,
            best: bestScore,
            newBest: didWinRun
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
        handleTouchDown(at: touch.location(in: self))
    }

    override func touchesMoved(with event: NSEvent) {
        guard touchActive,
              let touch = event.touches(matching: .touching, in: self).first
        else { return }
        handleTouchMoved(at: touch.location(in: self))
    }

    override func touchesEnded(with event: NSEvent) {
        handleTouchUp()
    }

    override func touchesCancelled(with event: NSEvent) {
        handleTouchUp()
    }

    private func handleTouchDown(at point: CGPoint) {
        let now = ProcessInfo.processInfo.systemUptime
        switch game.phase {
        case .ready:
            newRun()
        case .dead:
            guard game.deathElapsed >= RunnerTuning.restartGrace else { return }
            newRun()
        case .running:
            logger.debug("Touch began at \(point.x, privacy: .public)")
            touchActive = true
            touchStartY = point.y
            swipedDown = false
            pendingJumpAt = now + Self.tapGrace
        }
    }

    private func handleTouchMoved(at point: CGPoint) {
        guard touchActive, game.phase == .running else { return }
        if !swipedDown, touchStartY - point.y > 3.5 {
            swipedDown = true
            pendingJumpAt = nil
            game.pressSlide()
        }
    }

    private func handleTouchUp() {
        if pendingJumpAt != nil, !swipedDown, game.phase == .running {
            game.pressJump()
            game.releaseJump()
        }
        pendingJumpAt = nil
        touchActive = false
        game.releaseJump()
        game.releaseSlide()
    }

    // MARK: - Gesture fallback

    @objc private func fallbackClick(_ gesture: NSClickGestureRecognizer) {
        guard !receivedRawTouches else { return }
        switch game.phase {
        case .ready:
            newRun()
        case .dead:
            guard game.deathElapsed >= RunnerTuning.restartGrace else { return }
            newRun()
        case .running:
            game.pressJump()
            game.releaseJump()
        }
    }

    @objc private func fallbackPan(_ gesture: NSPanGestureRecognizer) {
        guard !receivedRawTouches else { return }
        switch gesture.state {
        case .began:
            swipedDown = false
        case .changed:
            guard game.phase == .running else { return }
            if gesture.translation(in: self).y < -4 {
                swipedDown = true
                game.pressSlide()
            }
        case .ended, .cancelled, .failed:
            game.releaseSlide()
        default:
            break
        }
    }
}
