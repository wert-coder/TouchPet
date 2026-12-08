import AppKit
import MochiRunKit

/// The menu bar cat and the game's small menu. Items are rebuilt on open so
/// the best score, current score, and presentation state are always current.
final class MochiRunMenuBarController: NSObject, NSMenuDelegate {
    struct Snapshot {
        var best: Int
        var score: Int
        var phase: RunnerPhase
        var isPresented: Bool

        static let empty = Snapshot(best: 0, score: 0, phase: .ready, isPresented: false)
    }

    var stateProvider: (() -> Snapshot)?
    var onShow: (() -> Void)?
    var onHide: (() -> Void)?
    var onNewRun: (() -> Void)?
    var onResetBest: (() -> Void)?
    var onAbout: (() -> Void)?
    var onQuit: (() -> Void)?

    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let menu = NSMenu()
    private let headerItem = NSMenuItem(title: "MochiRun", action: nil, keyEquivalent: "")
    private let bestItem = NSMenuItem(title: "Best 00000", action: nil, keyEquivalent: "")
    private let scoreItem = NSMenuItem(title: "Score 00000", action: nil, keyEquivalent: "")
    private let showItem = NSMenuItem(title: "Show Touch Bar", action: nil, keyEquivalent: "")
    private let hideItem = NSMenuItem(title: "Hide Touch Bar", action: nil, keyEquivalent: "")
    private let newRunItem = NSMenuItem(title: "New Run", action: nil, keyEquivalent: "")
    private let resetItem = NSMenuItem(title: "Reset Best Score…", action: nil, keyEquivalent: "")
    private let aboutItem = NSMenuItem(title: "About MochiRun", action: nil, keyEquivalent: "")
    private let quitItem = NSMenuItem(title: "Quit MochiRun", action: nil, keyEquivalent: "")

    func install() {
        guard let button = statusItem.button else { return }
        button.title = "🐈"
        button.toolTip = "MochiRun — a Touch Bar game"
        button.font = NSFont.systemFont(ofSize: 15)

        headerItem.isEnabled = false
        bestItem.isEnabled = false
        scoreItem.isEnabled = false
        // The controller sets item state in `menuNeedsUpdate`; AppKit's
        // automatic enabling would override it and leave Show/Hide both live.
        menu.autoenablesItems = false
        menu.delegate = self
        menu.addItem(headerItem)
        menu.addItem(bestItem)
        menu.addItem(scoreItem)
        menu.addItem(.separator())
        menu.addItem(showItem)
        menu.addItem(hideItem)
        menu.addItem(newRunItem)
        menu.addItem(.separator())
        menu.addItem(resetItem)
        menu.addItem(.separator())
        menu.addItem(aboutItem)
        menu.addItem(quitItem)

        for item in [showItem, hideItem, newRunItem, resetItem, aboutItem, quitItem] {
            item.target = self
        }
        showItem.action = #selector(showTapped)
        hideItem.action = #selector(hideTapped)
        newRunItem.action = #selector(newRunTapped)
        resetItem.action = #selector(resetTapped)
        aboutItem.action = #selector(aboutTapped)
        quitItem.action = #selector(quitTapped)

        statusItem.menu = menu
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        let snapshot = stateProvider?() ?? .empty
        bestItem.title = String(format: "Best %05d", min(99999, snapshot.best))
        scoreItem.title = String(format: "Score %05d", min(99999, snapshot.score))
        showItem.isEnabled = !snapshot.isPresented
        hideItem.isEnabled = snapshot.isPresented
        newRunItem.title = snapshot.phase == .running ? "Restart Run" : "New Run"
        resetItem.isEnabled = snapshot.best > 0
    }

    @objc private func showTapped() { onShow?() }
    @objc private func hideTapped() { onHide?() }
    @objc private func newRunTapped() { onNewRun?() }
    @objc private func resetTapped() { onResetBest?() }
    @objc private func aboutTapped() { onAbout?() }
    @objc private func quitTapped() { onQuit?() }
}
