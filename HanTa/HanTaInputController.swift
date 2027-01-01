import AppKit
import Carbon.HIToolbox
import HanTaEngine
import InputMethodKit

/// One per text session. It owns the composition; `HanTaEngine` decides what each key does.
///
/// InputMethodKit finds this class by the name in `InputMethodServerControllerClass`, hence the explicit `@objc` name.
@objc(HanTaInputController)
final class HanTaInputController: IMKInputController {
    private var state = InputState()
    private let modes = ModeController.shared
    /// Bundle ID of the app being typed into. Kept, because asking for it is a call to that app.
    private var app: String?

    override func recognizedEvents(_ sender: Any!) -> Int {
        Int(NSEvent.EventTypeMask([.keyDown, .flagsChanged]).rawValue)
    }

    override func handle(_ event: NSEvent!, client sender: Any!) -> Bool {
        guard let event, let input = KeyInput(event), let client = IMKTextClient(sender) else { return false }
        // In safe mode and in password fields HanTa does nothing at all.
        guard !SafetyValve.shared.isOn, !IsSecureEventInputEnabled() else {
            commit(to: client)
            return false
        }

        if app == nil { app = client.app }
        state.mode = modes.mode
        let result = InputRouter.handle(
            input, state: state, switchKey: modes.switchKey, candidates: HanjaStore.shared.candidates)
        apply(result, to: client)
        let isSwitched = result.state.mode != modes.mode
        if isSwitched || input.isTyping { modes.use(result.state.mode, in: app) }
        if isSwitched { ModeIndicator.shared.show(modes.mode, near: client.cursorRect()) }
        return result.isConsumed
    }

    override func activateServer(_ sender: Any!) {
        super.activateServer(sender)
        guard let client = IMKTextClient(sender) else { return }
        app = client.app
        guard modes.enter(app), !SafetyValve.shared.isOn else { return }
        // Later, because the field that is losing focus may still be about to hide the badge.
        DispatchQueue.main.async { [modes] in
            guard !IsSecureEventInputEnabled() else { return }
            ModeIndicator.shared.show(modes.mode, near: client.cursorRect())
        }
    }

    // Both callbacks below must commit: the app may send only one of them, and a missed one loses the last syllable.

    override func deactivateServer(_ sender: Any!) {
        if let client = IMKTextClient(sender) { commit(to: client) }
        ModeIndicator.shared.hide()
        super.deactivateServer(sender)
    }

    override func commitComposition(_ sender: Any!) {
        if let client = IMKTextClient(sender) { commit(to: client) }
    }

    // MARK: Input menu

    /// macOS asks for this every time the menu opens, and sends the actions back to this controller.
    override func menu() -> NSMenu! {
        let isSafe = SafetyValve.shared.isOn
        let menu = NSMenu()
        menu.autoenablesItems = false
        func add(_ title: String, _ action: Selector, isOn: Bool = false, isEnabled: Bool = true) {
            let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
            item.target = self
            item.state = isOn ? .on : .off
            item.isEnabled = isEnabled
            menu.addItem(item)
        }
        add(String(localized: "mode.hangul"), #selector(useHangul), isOn: !isSafe && modes.mode == .hangul, isEnabled: !isSafe)
        add(String(localized: "mode.latin"), #selector(useLatin), isOn: !isSafe && modes.mode == .latin, isEnabled: !isSafe)
        menu.addItem(.separator())
        add(String(localized: "menu.safeMode"), #selector(toggleSafeMode), isOn: isSafe)
        menu.addItem(.separator())
        add(String(localized: "menu.settings"), #selector(showPreferences))
        add(String(localized: "menu.about"), #selector(showAbout))
        return menu
    }

    @objc private func useHangul(_ sender: Any?) { select(.hangul) }
    @objc private func useLatin(_ sender: Any?) { select(.latin) }

    @objc private func toggleSafeMode(_ sender: Any?) {
        commitToCurrentClient()
        SafetyValve.shared.toggle()
    }

    override func showPreferences(_ sender: Any!) { SettingsWindow.shared.show() }
    @objc private func showAbout(_ sender: Any?) { SettingsWindow.shared.show(.about) }

    private func select(_ mode: InputMode) {
        commitToCurrentClient()
        modes.use(mode, in: app)
    }

    private func commitToCurrentClient() {
        if let client = IMKTextClient(client()) { commit(to: client) }
    }

    // MARK: Applying results

    private func choose(_ index: Int) {
        guard let client = IMKTextClient(client()) else { return }
        apply(InputRouter.choose(index, state: state), to: client)
    }

    private func commit(to client: TextClient) {
        apply(InputRouter.flush(state), to: client)
    }

    private func apply(_ result: InputResult, to client: TextClient) {
        let wasComposing = !state.composition.isEmpty
        let previousConversion = state.conversion
        state = result.state
        // Inserting text replaces the composition on screen, so the old one needs no separate removal.
        if !result.commit.isEmpty { client.insert(result.commit) }
        if !state.composition.isEmpty || (wasComposing && result.commit.isEmpty) {
            client.showComposition(state.composition.text)
        }
        if let chosen = result.chosen { HanjaStore.shared.record(chosen) }
        guard state.conversion != previousConversion else { return }
        if let conversion = state.conversion {
            CandidateWindow.shared.show(conversion, near: client.cursorRect()) { [weak self] in self?.choose($0) }
        } else {
            CandidateWindow.shared.hide()
        }
    }
}

private extension KeyInput {
    /// A plain key, as opposed to a shortcut or a modifier key.
    var isTyping: Bool {
        if case .keyDown(_, let modifiers) = self { return modifiers.isSubset(of: .shift) }
        return false
    }

    init?(_ event: NSEvent) {
        let modifiers = KeyModifiers(event.modifierFlags)
        switch event.type {
        case .keyDown: self = .keyDown(keyCode: event.keyCode, modifiers: modifiers)
        case .flagsChanged: self = .modifiersChanged(keyCode: event.keyCode, modifiers: modifiers)
        default: return nil
        }
    }
}

private extension KeyModifiers {
    init(_ flags: NSEvent.ModifierFlags) {
        self = []
        if flags.contains(.shift) { insert(.shift) }
        if flags.contains(.control) { insert(.control) }
        if flags.contains(.option) { insert(.option) }
        if flags.contains(.command) { insert(.command) }
    }
}
