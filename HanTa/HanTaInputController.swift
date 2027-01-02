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
    private var deadKeys = DeadKeys()
    /// A word that is about to replace its Hangul.
    private var replacement: (() -> Void)?
    private let modes = ModeController.shared
    /// Bundle ID of the app being typed into. Kept, because asking for it is a call to that app.
    private var app: String?

    override func recognizedEvents(_ sender: Any!) -> Int {
        Int(NSEvent.EventTypeMask([.keyDown, .flagsChanged, .leftMouseDown, .rightMouseDown]).rawValue)
    }

    override func handle(_ event: NSEvent!, client sender: Any!) -> Bool {
        finishReplacement()
        guard let event, let client = IMKTextClient(sender) else { return false }
        // Commit before the app handles the click. Left to `commitComposition`, the text would arrive after it and pull the
        // cursor back.
        guard let input = KeyInput(event) else {
            commit(to: client)
            return false
        }
        // In safe mode and in password fields HanTa does nothing at all.
        guard !SafetyValve.shared.isOn, !IsSecureEventInputEnabled() else {
            commit(to: client)
            return false
        }

        if app == nil { app = client.app }
        state.mode = modes.mode
        let result = InputRouter.handle(
            input, state: state, switchKey: modes.switchKey
        ) { syllable, preceding in
            // Offer words only where the app lets HanTa see that it can replace the right text.
            HanjaStore.shared.candidates(for: syllable, after: !preceding.isEmpty && client.isPreceded(by: preceding) ? preceding : "")
        }
        apply(result, to: client)
        let isSwitched = result.state.mode != modes.mode
        if isSwitched || input.isTyping { modes.use(result.state.mode, in: app) }
        if isSwitched {
            commitAccent(to: client)
            ModeIndicator.shared.show(modes.mode, near: client.cursorRect())
        } else if modes.mode == .latin {
            return combineAccent(event, in: client)
        }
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

    /// Returns true when the key was part of an accented character.
    private func combineAccent(_ event: NSEvent, in client: TextClient) -> Bool {
        let flags = event.modifierFlags
        guard flags.isDisjoint(with: [.command, .control]), let layout = DeadKeys.currentLayout else {
            commitAccent(to: client)
            return false
        }
        guard event.type == .keyDown else { return false }
        switch deadKeys.handle(
            keyCode: event.keyCode, shift: flags.contains(.shift), option: flags.contains(.option),
            capsLock: flags.contains(.capsLock), layout: layout
        ) {
        case .pass: return false
        case .wait(let accent): client.showComposition(accent)
        case .insert(let text): client.insert(text)
        case .insertAndPass(let accent):
            client.insert(accent)
            return false
        case .cancel: client.showComposition("")
        }
        return true
    }

    private func commitAccent(to client: TextClient) {
        if let accent = deadKeys.accent { client.insert(accent) }
        deadKeys.reset()
    }

    private func commit(to client: TextClient) {
        finishReplacement()
        commitAccent(to: client)
        apply(InputRouter.flush(state), to: client)
    }

    private func apply(_ result: InputResult, to client: TextClient) {
        let wasComposing = !state.composition.isEmpty
        let previous = state
        state = result.state
        // Inserting text replaces the composition on screen, so the old one needs no separate removal.
        if result.replacedCount > 0 {
            replaceWord(result, before: previous, in: client)
        } else if !result.commit.isEmpty {
            client.insert(result.commit)
        }
        if !state.composition.isEmpty || (wasComposing && result.commit.isEmpty) {
            client.showComposition(state.composition.text)
        }
        // A word is counted once the next key shows where it ends.
        if let chosen = result.chosen, result.replacedCount == 0 { HanjaStore.shared.record(chosen) }
        if let word = result.word { HanjaStore.shared.record(word) }
        guard state.conversion != previous.conversion else { return }
        if let conversion = state.conversion {
            CandidateWindow.shared.show(conversion, near: client.cursorRect()) { [weak self] in self?.choose($0) }
        } else {
            CandidateWindow.shared.hide()
        }
    }

    /// Waits until the app is done with the key. Chrome and Electron apps hold back ordinary text until then, but replace a
    /// range at once, which would put the two in the wrong order.
    private func replaceWord(_ result: InputResult, before previous: InputState, in client: TextClient) {
        replacement = { [unowned self] in
            let replaced = String(previous.preceding.suffix(result.replacedCount))
            if client.isPreceded(by: replaced) {
                client.insert(result.commit, replacing: replaced, and: previous.composition.text)
            } else {
                // The text changed while the list was open. Keep what was typed.
                client.insert(previous.composition.text)
                state = InputState(mode: state.mode)
            }
        }
        DispatchQueue.main.async { [weak self] in self?.finishReplacement() }
    }

    /// Must run before anything else reaches the app.
    private func finishReplacement() {
        let pending = replacement
        replacement = nil
        pending?()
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
