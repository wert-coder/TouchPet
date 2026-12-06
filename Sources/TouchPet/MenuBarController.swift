import AppKit

/// The paw in the menu bar and everything behind it. The menu is rebuilt on
/// open so the happiness readout and Escape checkmark are always current.
final class MenuBarController: NSObject, NSMenuDelegate {
    struct Snapshot {
        var happinessPercent: Int
        var totalPets: Int
        var escapeEnabled: Bool
    }

    var stateProvider: (() -> Snapshot)?
    var onShow: (() -> Void)?
    var onHide: (() -> Void)?
    var onToggleEscape: (() -> Void)?
    var onAccessibilitySettings: (() -> Void)?
    var onAbout: (() -> Void)?
    var onQuit: (() -> Void)?

    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let menu = NSMenu()

    func install() {
        if let button = statusItem.button {
            let image = NSImage(systemSymbolName: "pawprint.fill", accessibilityDescription: "TouchPet")
            image?.isTemplate = true
            button.image = image
            button.toolTip = "TouchPet"
        }
        menu.delegate = self
        statusItem.menu = menu
        rebuild()
    }

    func refresh() {
        rebuild()
    }

    func menuWillOpen(_ menu: NSMenu) {
        rebuild()
    }

    private func rebuild() {
        menu.removeAllItems()

        let snapshot = stateProvider?() ?? Snapshot(happinessPercent: 0, totalPets: 0, escapeEnabled: true)

        let header = NSMenuItem(
            title: "TouchPet — \(snapshot.happinessPercent)% happy · \(snapshot.totalPets) pets",
            action: nil,
            keyEquivalent: ""
        )
        header.isEnabled = false
        menu.addItem(header)
        menu.addItem(.separator())

        menu.addItem(menuItem("Show on Touch Bar", action: #selector(showPet)))
        menu.addItem(menuItem("Hide from Touch Bar", action: #selector(hidePet)))
        menu.addItem(.separator())

        let escape = menuItem("Show Escape Key on Bar", action: #selector(toggleEscape))
        escape.state = snapshot.escapeEnabled ? .on : .off
        menu.addItem(escape)
        if snapshot.escapeEnabled {
            menu.addItem(menuItem("Accessibility for Escape…", action: #selector(openAccessibility)))
        }
        menu.addItem(.separator())

        menu.addItem(menuItem("About TouchPet", action: #selector(showAbout)))
        let quit = menuItem("Quit TouchPet", action: #selector(quit))
        quit.keyEquivalent = "q"
        menu.addItem(quit)
    }
    private func menuItem(_ title: String, action: Selector) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        return item
    }

    @objc private func showPet() { onShow?() }
    @objc private func hidePet() { onHide?() }
    @objc private func toggleEscape() { onToggleEscape?() }
    @objc private func openAccessibility() { onAccessibilitySettings?() }
    @objc private func showAbout() { onAbout?() }
    @objc private func quit() { onQuit?() }
}
