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

        state.mode = modes.mode
        let result = InputRouter.handle(
            input, state: state, switchKey: modes.switchKey, candidates: HanjaStore.shared.candidates)
        apply(result, to: client)
        if result.state.mode != modes.mode {
            modes.mode = result.state.mode
            ModeIndicator.shared.show(modes.mode, near: client.cursorRect())
        }
        return result.isConsumed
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
