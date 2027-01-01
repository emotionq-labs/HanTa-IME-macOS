import AppKit
import SwiftUI

enum SettingsPane: Int, CaseIterable {
    case general, hanja, apps, about

    var title: String {
        switch self {
        case .general: return String(localized: "settings.general")
        case .hanja: return String(localized: "settings.hanja")
        case .apps: return String(localized: "settings.apps")
        case .about: return String(localized: "settings.about")
        }
    }

    var symbol: String {
        switch self {
        case .general: return "gearshape"
        case .hanja: return "character.book.closed"
        case .apps: return "macwindow.on.rectangle"
        case .about: return "info.circle"
        }
    }

    @ViewBuilder var content: some View {
        switch self {
        case .general: GeneralPane()
        case .hanja: HanjaPane()
        case .apps: AppsPane()
        case .about: AboutPane()
        }
    }
}

/// Opened from the input menu. HanTa has no Dock icon or menu bar of its own.
final class SettingsWindow {
    static let shared = SettingsWindow()

    private lazy var tabs: NSTabViewController = {
        let tabs = NSTabViewController()
        tabs.tabStyle = .toolbar
        for pane in SettingsPane.allCases {
            let host = NSHostingController(rootView: AnyView(pane.content.frame(width: 540)))
            host.sizingOptions = .preferredContentSize
            host.title = pane.title
            let item = NSTabViewItem(viewController: host)
            item.label = pane.title
            item.image = NSImage(systemSymbolName: pane.symbol, accessibilityDescription: nil)
            tabs.addTabViewItem(item)
        }
        return tabs
    }()

    private(set) lazy var window: NSWindow = {
        let window = ClosableWindow(contentViewController: tabs)
        window.styleMask = [.titled, .closable, .miniaturizable]
        window.toolbarStyle = .preference
        window.isReleasedWhenClosed = false
        window.center()
        return window
    }()

    func show(_ pane: SettingsPane? = nil) {
        if let pane { tabs.selectedTabViewItemIndex = pane.rawValue }
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        window.orderFrontRegardless()
    }
}

/// Without a main menu nothing else would handle Command+W.
private final class ClosableWindow: NSWindow {
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if event.modifierFlags.intersection(.deviceIndependentFlagsMask) == .command,
           event.charactersIgnoringModifiers == "w" {
            performClose(nil)
            return true
        }
        return super.performKeyEquivalent(with: event)
    }
}
