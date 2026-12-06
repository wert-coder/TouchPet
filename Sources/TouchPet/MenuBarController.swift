import AppKit
import TouchPetKit

/// The paw in the menu bar and everything behind it. The menu is rebuilt on
/// open so happiness, Escape, and the current scene/companion are current.
final class MenuBarController: NSObject, NSMenuDelegate {
    struct Snapshot {
        var happinessPercent: Int
        var totalPets: Int
        var escapeEnabled: Bool
        var selection: WorldSelection

        static let empty = Snapshot(
            happinessPercent: 0,
            totalPets: 0,
            escapeEnabled: true,
            selection: .default
        )
    }

    var stateProvider: (() -> Snapshot)?
    var onShow: (() -> Void)?
    var onHide: (() -> Void)?
    var onToggleEscape: (() -> Void)?
    var onAccessibilitySettings: (() -> Void)?
    var onSelectScene: ((SceneID) -> Void)?
    var onSelectCharacter: ((PetID) -> Void)?
    var onSurprise: (() -> Void)?
    var onAbout: (() -> Void)?
    var onQuit: (() -> Void)?

    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let menu = NSMenu()
    private var previewCache: [String: NSImage] = [:]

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

    /// Rebuilding on open keeps the header, checkmarks, and previews current
    /// without mutating the menu while AppKit is dispatching an item action.
    func menuNeedsUpdate(_ menu: NSMenu) {
        rebuild()
    }

    /// Preview bitmaps are only needed while the menu is on screen. Releasing
    /// them keeps the app's physical footprint flat across many switches;
    /// re-rendering eight previews on the next open costs under a millisecond.
    func menuDidClose(_ menu: NSMenu) {
        previewCache.removeAll()
        // Drop the items too: each one retains its preview image. The menu is
        // rebuilt by `menuNeedsUpdate` before it is shown again.
        menu.removeAllItems()
    }

    private func rebuild() {
        menu.removeAllItems()

        let snapshot = stateProvider?() ?? .empty

        let header = NSMenuItem(
            title: "TouchPet — \(snapshot.happinessPercent)% happy · \(snapshot.totalPets) pets",
            action: nil,
            keyEquivalent: ""
        )
        header.isEnabled = false
        menu.addItem(header)

        let place = NSMenuItem(
            title: "\(snapshot.selection.scene.displayName) · \(snapshot.selection.character.displayName)",
            action: nil,
            keyEquivalent: ""
        )
        place.isEnabled = false
        menu.addItem(place)
        menu.addItem(.separator())

        menu.addItem(menuItem("Show on Touch Bar", action: #selector(showPet)))
        menu.addItem(menuItem("Hide from Touch Bar", action: #selector(hidePet)))
        menu.addItem(.separator())

        let sceneItem = NSMenuItem(title: "Scene", action: nil, keyEquivalent: "")
        sceneItem.image = NSImage(systemSymbolName: "photo.on.rectangle", accessibilityDescription: nil)
        sceneItem.submenu = makeSceneMenu(snapshot: snapshot)
        menu.addItem(sceneItem)

        let characterItem = NSMenuItem(title: "Character", action: nil, keyEquivalent: "")
        characterItem.image = NSImage(systemSymbolName: "pawprint.circle", accessibilityDescription: nil)
        characterItem.submenu = makeCharacterMenu(snapshot: snapshot)
        menu.addItem(characterItem)

        let surprise = menuItem("Surprise Me", action: #selector(surpriseMe))
        surprise.image = NSImage(systemSymbolName: "sparkles", accessibilityDescription: nil)
        menu.addItem(surprise)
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

    private func makeSceneMenu(snapshot: Snapshot) -> NSMenu {
        let submenu = NSMenu(title: "Scene")
        for scene in SceneCatalog.all {
            let style = SceneCatalog.style(for: scene)
            let item = NSMenuItem(
                title: scene.displayName,
                action: #selector(selectScene(_:)),
                keyEquivalent: ""
            )
            item.target = self
            item.representedObject = scene.rawValue
            item.state = snapshot.selection.scene == scene ? .on : .off
            item.toolTip = style.tagline
            item.image = scenePreview(scene, character: snapshot.selection.character)
            submenu.addItem(item)
        }
        return submenu
    }

    private func makeCharacterMenu(snapshot: Snapshot) -> NSMenu {
        let submenu = NSMenu(title: "Character")
        for character in PetID.allCases {
            let item = NSMenuItem(
                title: character.displayName,
                action: #selector(selectCharacter(_:)),
                keyEquivalent: ""
            )
            item.target = self
            item.representedObject = character.rawValue
            item.state = snapshot.selection.character == character ? .on : .off
            item.image = characterPreview(character)
            submenu.addItem(item)
        }
        return submenu
    }

    // MARK: - Previews

    private func scenePreview(_ scene: SceneID, character: PetID) -> NSImage? {
        let key = "scene:\(scene.rawValue):\(character.rawValue)"
        if let cached = previewCache[key] { return cached }

        let width = 140
        var sitting = CatPose()
        sitting.sitting = true
        let canvas = WorldRenderer.render(
            state: SceneState(catX: Double(width) / 2, catPose: sitting),
            options: SceneOptions(
                width: width,
                hour: SceneCatalog.style(for: scene).previewHour,
                time: 3
            ),
            selection: WorldSelection(scene: scene, character: character)
        )
        let image = makeImage(
            from: canvas.scaled(by: 2),
            pointSize: NSSize(width: width, height: WorldRenderer.barHeight)
        )
        previewCache[key] = image
        return image
    }

    private func characterPreview(_ character: PetID) -> NSImage? {
        let key = "character:\(character.rawValue)"
        if let cached = previewCache[key] { return cached }

        var sitting = CatPose()
        sitting.sitting = true
        let canvas = PetSprite.render(sitting, character: PetCatalog.character(for: character))
        let image = makeImage(
            from: canvas.scaled(by: 3),
            pointSize: NSSize(width: CatSprite.width, height: CatSprite.height)
        )
        previewCache[key] = image
        return image
    }

    private func makeImage(from canvas: Canvas, pointSize: NSSize) -> NSImage? {
        guard let cgImage = canvas.makeCGImage() else { return nil }
        let image = NSImage(cgImage: cgImage, size: pointSize)
        image.isTemplate = false
        return image
    }

    private func menuItem(_ title: String, action: Selector) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        return item
    }

    // MARK: - Actions

    @objc private func showPet() { onShow?() }
    @objc private func hidePet() { onHide?() }
    @objc private func toggleEscape() { onToggleEscape?() }
    @objc private func openAccessibility() { onAccessibilitySettings?() }
    @objc private func showAbout() { onAbout?() }
    @objc private func quit() { onQuit?() }

    @objc private func selectScene(_ sender: NSMenuItem) {
        guard let rawValue = sender.representedObject as? String,
              let scene = SceneID(rawValue: rawValue)
        else { return }
        onSelectScene?(scene)
    }

    @objc private func selectCharacter(_ sender: NSMenuItem) {
        guard let rawValue = sender.representedObject as? String,
              let character = PetID(rawValue: rawValue)
        else { return }
        onSelectCharacter?(character)
    }

    @objc private func surpriseMe() {
        onSurprise?()
    }
}
