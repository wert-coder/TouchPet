import AppKit

/// The only place that touches private macOS frameworks.
///
/// A background app can only own the Touch Bar's app region through the same
/// undocumented calls used by Pock, MTMR, and Finbar:
///
/// - `+[NSTouchBar presentSystemModalTouchBar:placement:systemTrayItemIdentifier:]`
///   Placement `0` keeps the Control Strip visible; `1` hides it.
/// - `+[NSTouchBar dismissSystemModalTouchBar:]` restores the normal bar.
/// - `+[NSTouchBarItem addSystemTrayItem:]` / `removeSystemTrayItem:`
///   register an app's button in the Control Strip.
/// - `DFRElementSetControlStripPresenceForIdentifier` shows or hides that
///   button (also used to recover after sleep or a ControlStrip restart).
/// - `DFRSystemModalShowsCloseBoxWhenFrontMost` suppresses the system ✕.
///
/// Everything is looked up at runtime. If Apple removes a symbol, the app
/// reports it at launch instead of crashing.
public enum PrivateTouchBar {
    public static let frameworkPath = "/System/Library/PrivateFrameworks/DFRFoundation.framework/DFRFoundation"

    private static let framework: UnsafeMutableRawPointer? = dlopen(frameworkPath, RTLD_NOW)

    private static let presentSelector =
        NSSelectorFromString("presentSystemModalTouchBar:placement:systemTrayItemIdentifier:")
    private static let minimizeSelector = NSSelectorFromString("minimizeSystemModalTouchBar:")
    private static let dismissSelector = NSSelectorFromString("dismissSystemModalTouchBar:")
    private static let addTraySelector = NSSelectorFromString("addSystemTrayItem:")
    private static let removeTraySelector = NSSelectorFromString("removeSystemTrayItem:")

    /// Names of the symbols this macOS does not provide. Empty means healthy.
    public static var missingPieces: [String] {
        var missing: [String] = []
        if class_getClassMethod(NSTouchBar.self, presentSelector) == nil {
            missing.append("NSTouchBar.presentSystemModalTouchBar")
        }
        if class_getClassMethod(NSTouchBar.self, dismissSelector) == nil {
            missing.append("NSTouchBar.dismissSystemModalTouchBar")
        }
        if class_getClassMethod(NSTouchBarItem.self, addTraySelector) == nil {
            missing.append("NSTouchBarItem.addSystemTrayItem")
        }
        if symbol("DFRElementSetControlStripPresenceForIdentifier") == nil {
            missing.append("DFRElementSetControlStripPresenceForIdentifier")
        }
        return missing
    }

    public static func present(
        _ touchBar: NSTouchBar,
        keepControlStrip: Bool,
        trayIdentifier: NSTouchBarItem.Identifier
    ) {
        guard let method = class_getClassMethod(NSTouchBar.self, presentSelector) else { return }
        typealias Present = @convention(c) (AnyObject, Selector, AnyObject, Int64, AnyObject?) -> Void
        let present = unsafeBitCast(method_getImplementation(method), to: Present.self)

        // Binding the bar to the tray item hides the Control Strip on recent
        // macOS versions regardless of placement, so only bind it when the
        // Control Strip is intentionally hidden.
        let tray: AnyObject? = keepControlStrip ? nil : trayIdentifier.rawValue as NSString
        present(NSTouchBar.self, presentSelector, touchBar, keepControlStrip ? 0 : 1, tray)
    }

    /// Hides the bar but keeps it ready to present again. Falls back to
    /// dismissal if this macOS no longer has the minimize call.
    public static func minimize(_ touchBar: NSTouchBar) {
        if class_getClassMethod(NSTouchBar.self, minimizeSelector) != nil {
            callClassMethod(NSTouchBar.self, minimizeSelector, touchBar)
        } else {
            dismiss(touchBar)
        }
    }

    public static func dismiss(_ touchBar: NSTouchBar) {
        callClassMethod(NSTouchBar.self, dismissSelector, touchBar)
    }

    public static func addTrayItem(_ item: NSTouchBarItem) {
        callClassMethod(NSTouchBarItem.self, addTraySelector, item)
    }

    public static func removeTrayItem(_ item: NSTouchBarItem) {
        callClassMethod(NSTouchBarItem.self, removeTraySelector, item)
    }

    public static func setControlStripPresence(_ identifier: NSTouchBarItem.Identifier, present: Bool) {
        guard let pointer = symbol("DFRElementSetControlStripPresenceForIdentifier") else { return }
        typealias SetPresence = @convention(c) (CFString, ObjCBool) -> Void
        unsafeBitCast(pointer, to: SetPresence.self)(identifier.rawValue as CFString, ObjCBool(present))
    }

    public static func showCloseBoxWhenFrontMost(_ show: Bool) {
        guard let pointer = symbol("DFRSystemModalShowsCloseBoxWhenFrontMost") else { return }
        typealias ShowCloseBox = @convention(c) (ObjCBool) -> Void
        unsafeBitCast(pointer, to: ShowCloseBox.self)(ObjCBool(show))
    }

    private static func symbol(_ name: String) -> UnsafeMutableRawPointer? {
        guard let framework else { return nil }
        return dlsym(framework, name)
    }

    private static func callClassMethod(_ type: AnyClass, _ selector: Selector, _ argument: AnyObject) {
        guard let method = class_getClassMethod(type, selector) else { return }
        typealias OneArgument = @convention(c) (AnyObject, Selector, AnyObject) -> Void
        unsafeBitCast(method_getImplementation(method), to: OneArgument.self)(type, selector, argument)
    }
}
