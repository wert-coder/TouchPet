import AppKit
import MochiRunKit
import os
import TouchBarSupport

extension NSTouchBarItem.Identifier {
    static let mochiRunStage = NSTouchBarItem.Identifier("io.github.wertcoder.mochirun.stage")
    static let mochiRunTray = NSTouchBarItem.Identifier("io.github.wertcoder.mochirun.tray")
}

/// Owns the game: the Touch Bar stage, the menu bar cat, the high score, and
/// sleep/wake recovery. It deliberately has no Dock icon and no window.
final class MochiRunAppDelegate: NSObject, NSApplicationDelegate, NSTouchBarDelegate {
    private let logger = Logger(subsystem: MochiRunInfo.subsystem, category: "app")

    private let stageWidth: CGFloat = {
        if let override = ProcessInfo.processInfo.environment["MOCHIRUN_STAGE_WIDTH"],
           let value = Double(override),
           value >= 200 {
            return CGFloat(value)
        }
        return 620
    }()

    private let touchBar = NSTouchBar()
    private var stage: MochiRunStageView!
    private var trayItem: NSCustomTouchBarItem!
    private var menuBar: MochiRunMenuBarController!
    private var isPresented = false
    private var presenceTimer: Timer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        let missing = PrivateTouchBar.missingPieces
        guard missing.isEmpty else {
            reportUnsupportedSystem(missing)
            return
        }

        stage = MochiRunStageView(
            width: stageWidth,
            best: MochiRunStore.bestScore
        )
        stage.onBestScore = { score in
            MochiRunStore.save(bestScore: score)
        }

        touchBar.delegate = self
        touchBar.defaultItemIdentifiers = [.mochiRunStage]

        trayItem = NSCustomTouchBarItem(identifier: .mochiRunTray)
        trayItem.view = makeTrayButton()
        PrivateTouchBar.addTrayItem(trayItem)
        PrivateTouchBar.setControlStripPresence(.mochiRunTray, present: true)

        menuBar = MochiRunMenuBarController()
        configureMenu()
        menuBar.install()

        PrivateTouchBar.showCloseBoxWhenFrontMost(false)
        present()
        stage.start()
        scheduleHousekeeping()
        observeSystemNotifications()

        logger.info("MochiRun \(MochiRunInfo.version, privacy: .public) started")
    }

    func applicationWillTerminate(_ notification: Notification) {
        presenceTimer?.invalidate()
        stage?.stop()
        MochiRunStore.save(bestScore: stage?.bestScore ?? MochiRunStore.bestScore)
        PrivateTouchBar.dismiss(touchBar)
        if let trayItem {
            PrivateTouchBar.setControlStripPresence(.mochiRunTray, present: false)
            PrivateTouchBar.removeTrayItem(trayItem)
        }
        logger.info("MochiRun stopped")
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    // MARK: - Touch Bar

    func touchBar(
        _ touchBar: NSTouchBar,
        makeItemForIdentifier identifier: NSTouchBarItem.Identifier
    ) -> NSTouchBarItem? {
        guard identifier == .mochiRunStage else { return nil }
        let item = NSCustomTouchBarItem(identifier: identifier)
        item.view = stage
        return item
    }

    private func makeTrayButton() -> NSButton {
        let button = NSButton(title: "🐈", target: self, action: #selector(trayTapped))
        button.bezelStyle = .rounded
        button.toolTip = "MochiRun — play"
        return button
    }

    private func present() {
        guard !isPresented else {
            stage.start()
            return
        }
        PrivateTouchBar.showCloseBoxWhenFrontMost(false)
        PrivateTouchBar.present(
            touchBar,
            keepControlStrip: true,
            trayIdentifier: .mochiRunTray
        )
        PrivateTouchBar.showCloseBoxWhenFrontMost(false)
        isPresented = true
        stage.start()
    }

    @objc private func trayTapped() {
        // From the Control Strip the cat is a play button: open the game, or
        // start another round if it is already on screen.
        present()
        stage.newRun()
    }

    private func hide() {
        guard isPresented else { return }
        PrivateTouchBar.minimize(touchBar)
        isPresented = false
        stage.stop()
    }

    // MARK: - Menu

    private func configureMenu() {
        menuBar.stateProvider = { [weak self] in
            guard let self else { return .empty }
            return MochiRunMenuBarController.Snapshot(
                best: stage.bestScore,
                score: stage.currentScore,
                phase: stage.phase,
                isPresented: isPresented
            )
        }
        menuBar.onShow = { [weak self] in self?.present() }
        menuBar.onHide = { [weak self] in self?.hide() }
        menuBar.onNewRun = { [weak self] in
            guard let self else { return }
            present()
            stage.newRun()
        }
        menuBar.onResetBest = { [weak self] in self?.resetBest() }
        menuBar.onAbout = { [weak self] in self?.showAbout() }
        menuBar.onQuit = { NSApp.terminate(nil) }
    }

    private func resetBest() {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "Reset MochiRun's best score?"
        alert.informativeText = "The current best of \(stage.bestScore) will be cleared."
        alert.addButton(withTitle: "Reset")
        alert.addButton(withTitle: "Cancel")
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        stage.clearBestScore()
        MochiRunStore.resetBest()
    }

    private func showAbout() {
        NSApp.activate(ignoringOtherApps: true)
        let credits = NSAttributedString(
            string: """
            A tiny endless runner for the Touch Bar.
            Mochi's game, part of the TouchPet family.
            MIT licensed.
            """,
            attributes: [.font: NSFont.systemFont(ofSize: NSFont.smallSystemFontSize)]
        )
        NSApp.orderFrontStandardAboutPanel(options: [
            .applicationName: MochiRunInfo.name,
            .applicationVersion: MochiRunInfo.version,
            .credits: credits,
        ])
    }

    // MARK: - Housekeeping

    private func scheduleHousekeeping() {
        // Slept Macs sometimes drop the Control Strip button.
        presenceTimer = Timer(timeInterval: 30, repeats: true) { _ in
            PrivateTouchBar.setControlStripPresence(.mochiRunTray, present: true)
        }
        if let timer = presenceTimer {
            RunLoop.main.add(timer, forMode: .common)
        }
    }

    private func observeSystemNotifications() {
        let center = NSWorkspace.shared.notificationCenter
        for name in [
            NSWorkspace.didWakeNotification,
            NSWorkspace.screensDidWakeNotification,
            NSWorkspace.sessionDidBecomeActiveNotification,
        ] {
            center.addObserver(self, selector: #selector(systemWoke), name: name, object: nil)
        }
    }

    @objc private func systemWoke() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
            guard let self else { return }
            PrivateTouchBar.setControlStripPresence(.mochiRunTray, present: true)
            guard self.isPresented else { return }
            // Re-assert ownership: sleep can reset the bar.
            self.isPresented = false
            self.present()
        }
    }

    // MARK: - Failure reporting

    private func reportUnsupportedSystem(_ missing: [String]) {
        let message = "MochiRun needs private Touch Bar APIs that this macOS does not provide:\n\n"
            + missing.map { "• \($0)" }.joined(separator: "\n")
            + "\n\nMochiRun will quit. Please check for an updated version."
        logger.error("Unsupported system: \(missing.joined(separator: ", "), privacy: .public)")

        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.alertStyle = .critical
        alert.messageText = "MochiRun cannot run on this Mac"
        alert.informativeText = message
        alert.addButton(withTitle: "Quit")
        alert.runModal()
        NSApp.terminate(nil)
    }
}
