import AppKit
import ApplicationServices
import os

/// Posts a real Escape key press for the keycap drawn on the bar. macOS
/// requires Accessibility trust for synthetic keyboard events, so permission
/// is requested explicitly and failure is reported instead of ignored.
final class EscapeKeySender {
    private let logger = Logger(subsystem: TouchPetInfo.subsystem, category: "escape")

    /// Called when a key press is attempted without Accessibility trust.
    var onPermissionMissing: (() -> Void)?

    var isTrusted: Bool { AXIsProcessTrusted() }

    @discardableResult
    func sendEscape() -> Bool {
        guard AXIsProcessTrusted() else {
            logger.notice("Escape requested without Accessibility permission")
            onPermissionMissing?()
            return false
        }

        let source = CGEventSource(stateID: .hidSystemState)
        guard
            let keyDown = CGEvent(keyboardEventSource: source, virtualKey: 53, keyDown: true),
            let keyUp = CGEvent(keyboardEventSource: source, virtualKey: 53, keyDown: false)
        else {
            logger.error("Could not create Escape key events")
            return false
        }

        keyDown.flags = []
        keyUp.flags = []
        keyDown.post(tap: .cghidEventTap)
        keyUp.post(tap: .cghidEventTap)
        return true
    }

    /// Shows the system prompt that adds the app to Accessibility.
    func requestAccess() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
    }

    func openSystemSettings() {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") else {
            return
        }
        NSWorkspace.shared.open(url)
    }
}
