import AppKit
import os
import TouchBarSupport
import TouchPetKit

extension NSTouchBarItem.Identifier {
    static let touchPetStage = NSTouchBarItem.Identifier("io.github.wertcoder.touchpet.stage")
    static let touchPetTray = NSTouchBarItem.Identifier("io.github.wertcoder.touchpet.tray")
}

/// Owns the application: the Touch Bar stage, the menu bar paw, persistence,
/// sleep/wake recovery, and clean shutdown.
final class AppDelegate: NSObject, NSApplicationDelegate, NSTouchBarDelegate {
    private let logger = Logger(subsystem: TouchPetInfo.subsystem, category: "app")

    /// The usable app region on a Touch Bar MacBook Pro with the Control Strip
    /// visible is 621 pt (measured on Touch Bar hardware). The stage is one
    /// point narrower so it never clips. `TOUCHPET_STAGE_WIDTH` overrides this
    /// for measuring other Touch Bar layouts.
    private let stageWidth: CGFloat = {
        if let override = ProcessInfo.processInfo.environment["TOUCHPET_STAGE_WIDTH"],
           let value = Double(override),
           value >= 200 {
            return CGFloat(value)
        }
        return 620
    }()

    private let touchBar = NSTouchBar()
    private var stage: StageView!
    private var trayItem: NSCustomTouchBarItem!
    private var menuBar: MenuBarController!
    private let escapeSender = EscapeKeySender()

    private var store: StateStore!
    private var isPresented = false
    private var didExplainAccessibility = false
    private var saveTimer: Timer?
    private var presenceTimer: Timer?

    // MARK: - Lifecycle

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        let missing = PrivateTouchBar.missingPieces
        guard missing.isEmpty else {
            reportUnsupportedSystem(missing)
            return
        }

        store = StateStore()
        let saved = store.load() ?? .fresh
        let away = Date().timeIntervalSince(saved.lastSeen)
        var brain = PetBrain(
            x: 330,
            width: Double(stageWidth),
            happiness: saved.happiness,
            totalPets: saved.totalPets
        )
        brain.walk(to: 330)

        stage = StageView(
            width: stageWidth,
            brain: brain,
            selection: saved.selection
        )
        stage.onEscape = { [weak self] in self?.escapeTapped() }
        stage.onSelectionChange = { [weak self] in
            self?.saveState()
        }
        if let preference = UserDefaults.standard.object(forKey: TouchPetInfo.escapeKeyDefaultsKey) as? Bool {
            stage.showEscapeKey = preference
        } else {
            stage.showEscapeKey = !Self.hasPhysicalEscapeKey()
        }

        touchBar.delegate = self
        touchBar.defaultItemIdentifiers = [.touchPetStage]

        trayItem = NSCustomTouchBarItem(identifier: .touchPetTray)
        trayItem.view = makeTrayButton()
        PrivateTouchBar.addTrayItem(trayItem)
        PrivateTouchBar.setControlStripPresence(.touchPetTray, present: true)

        menuBar = MenuBarController()
        configureMenu()
        menuBar.install()

        PrivateTouchBar.showCloseBoxWhenFrontMost(false)
        present()
        stage.start()

        // A greeting after a real absence, not after an app restart.
        if away > 4 * 60 * 60 {
            stage.greet()
            logger.info("Welcome back after \(away / 3600, privacy: .public) hours")
        }

        scheduleHousekeeping()
        observeSystemNotifications()

        logger.info("TouchPet \(TouchPetInfo.version, privacy: .public) started; away \(away, privacy: .public)s")
    }

    func applicationWillTerminate(_ notification: Notification) {
        saveTimer?.invalidate()
        presenceTimer?.invalidate()
        saveState()
        stage?.stop()
        PrivateTouchBar.dismiss(touchBar)
        if let trayItem {
            PrivateTouchBar.setControlStripPresence(.touchPetTray, present: false)
            PrivateTouchBar.removeTrayItem(trayItem)
        }
        logger.info("TouchPet stopped")
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    // MARK: - Touch Bar presentation

    func touchBar(
        _ touchBar: NSTouchBar,
        makeItemForIdentifier identifier: NSTouchBarItem.Identifier
    ) -> NSTouchBarItem? {
        guard identifier == .touchPetStage else { return nil }
        let item = NSCustomTouchBarItem(identifier: identifier)
        item.view = stage
        return item
    }

    private func makeTrayButton() -> NSButton {
        let button = NSButton(title: "🐾", target: self, action: #selector(trayTapped))
        button.bezelStyle = .rounded
        button.toolTip = "TouchPet"
        return button
    }

    private func present() {
        guard !isPresented else { return }
        PrivateTouchBar.showCloseBoxWhenFrontMost(false)
        PrivateTouchBar.present(
            touchBar,
            keepControlStrip: true,
            trayIdentifier: .touchPetTray
        )
        PrivateTouchBar.showCloseBoxWhenFrontMost(false)
        isPresented = true
        stage.start()
    }

    private func hide() {
        guard isPresented else { return }
        PrivateTouchBar.minimize(touchBar)
        isPresented = false
        stage.stop()
        saveState()
    }

    @objc private func trayTapped() {
        if isPresented {
            // The paw is also a way to give the cat a pat without aiming.
            stage.pat()
        } else {
            present()
        }
    }

    // MARK: - Menu bar

    private func configureMenu() {
        menuBar.stateProvider = { [weak self] in
            guard let self else { return .empty }
            return MenuBarController.Snapshot(
                happinessPercent: stage.brain.happinessPercent,
                totalPets: stage.brain.totalPets,
                escapeEnabled: stage.showEscapeKey,
                selection: stage.selection
            )
        }
        menuBar.onShow = { [weak self] in self?.present() }
        menuBar.onHide = { [weak self] in self?.hide() }
        menuBar.onToggleEscape = { [weak self] in self?.toggleEscapeKey() }
        menuBar.onAccessibilitySettings = { [weak self] in self?.openAccessibilitySettings() }
        menuBar.onSelectScene = { [weak self] scene in self?.stage.select(scene: scene) }
        menuBar.onSelectCharacter = { [weak self] character in
            self?.stage.select(character: character)
        }
        menuBar.onSurprise = { [weak self] in self?.stage.surprise() }
        menuBar.onAbout = { [weak self] in self?.showAbout() }
        menuBar.onQuit = { NSApp.terminate(nil) }
    }

    private func toggleEscapeKey() {
        stage.showEscapeKey.toggle()
        UserDefaults.standard.set(stage.showEscapeKey, forKey: TouchPetInfo.escapeKeyDefaultsKey)
    }

    /// The Escape key exists for Touch Bar Macs that have no physical Escape
    /// key (2016–2019). It is opt-in, and off by default on this machine when
    /// a hardware Escape key is present.
    private static func hasPhysicalEscapeKey() -> Bool {
        var size = 0
        guard sysctlbyname("hw.model", nil, &size, nil, 0) == 0, size > 0 else { return false }
        var buffer = [CChar](repeating: 0, count: size)
        guard sysctlbyname("hw.model", &buffer, &size, nil, 0) == 0 else { return false }
        let model = String(cString: buffer)
        return model.hasPrefix("MacBookPro16,")
            || model.hasPrefix("MacBookPro17,")
            || model.hasPrefix("MacBookPro18,")
    }

    // MARK: - Escape key

    private func escapeTapped() {
        escapeSender.onPermissionMissing = { [weak self] in
            self?.explainAccessibilityOnce()
        }
        escapeSender.sendEscape()
    }

    private func explainAccessibilityOnce() {
        guard !didExplainAccessibility else { return }
        didExplainAccessibility = true

        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.alertStyle = .informational
        alert.messageText = "Let TouchPet press Escape?"
        alert.informativeText = """
        The esc key on the Touch Bar sends a real Escape key press, so it needs \
        Accessibility permission. Until you allow it in System Settings, the key \
        is still drawn but does not type anything.
        """
        alert.addButton(withTitle: "Open System Settings")
        alert.addButton(withTitle: "Not Now")
        if alert.runModal() == .alertFirstButtonReturn {
            escapeSender.requestAccess()
            escapeSender.openSystemSettings()
        }
    }

    private func openAccessibilitySettings() {
        escapeSender.requestAccess()
        escapeSender.openSystemSettings()
    }

    // MARK: - About

    private func showAbout() {
        NSApp.activate(ignoringOtherApps: true)
        let credits = NSAttributedString(
            string: "A tiny pixel cat for the Touch Bar.\nMIT licensed.",
            attributes: [.font: NSFont.systemFont(ofSize: NSFont.smallSystemFontSize)]
        )
        NSApp.orderFrontStandardAboutPanel(options: [
            .applicationName: TouchPetInfo.name,
            .applicationVersion: TouchPetInfo.version,
            .credits: credits,
        ])
    }

    // MARK: - Persistence and housekeeping

    private func saveState() {
        guard let stage, let store else { return }
        store.save(stage.currentState)
    }

    private func scheduleHousekeeping() {
        saveTimer = Timer(timeInterval: 60, repeats: true) { [weak self] _ in
            self?.saveState()
        }
        // Slept Macs sometimes drop the Control Strip button.
        presenceTimer = Timer(timeInterval: 30, repeats: true) { _ in
            PrivateTouchBar.setControlStripPresence(.touchPetTray, present: true)
        }
        for timer in [saveTimer, presenceTimer] {
            if let timer { RunLoop.main.add(timer, forMode: .common) }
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
            PrivateTouchBar.setControlStripPresence(.touchPetTray, present: true)
            if self.isPresented {
                // Re-assert ownership: the bar may have been reset by sleep.
                self.isPresented = false
                self.present()
            }
        }
    }

    // MARK: - Failure reporting

    private func reportUnsupportedSystem(_ missing: [String]) {
        let message = "TouchPet needs private Touch Bar APIs that this macOS does not provide:\n\n"
            + missing.map { "• \($0)" }.joined(separator: "\n")
            + "\n\nTouchPet will quit. Please check for an updated version."
        logger.error("Unsupported system: \(missing.joined(separator: ", "), privacy: .public)")

        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.alertStyle = .critical
        alert.messageText = "TouchPet cannot run on this Mac"
        alert.informativeText = message
        alert.addButton(withTitle: "Quit")
        alert.runModal()
        NSApp.terminate(nil)
    }
}
