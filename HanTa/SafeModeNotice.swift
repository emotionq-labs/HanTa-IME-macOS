import AppKit
import SwiftUI

/// Tells the person why Hangul stopped after safe mode turned itself on. It never takes the keyboard away from the app
/// being typed into, and it stays until a button is clicked.
final class SafeModeNotice {
    static let shared = SafeModeNotice()

    private static let margin: CGFloat = 16

    private(set) lazy var panel: NSPanel = {
        let panel = NSPanel(
            contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        panel.level = .statusBar
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.contentView = NSHostingView(rootView: NoticeView(
            keep: { [weak self] in self?.close() },
            leave: { [weak self] in
                if SafetyValve.shared.isOn { SafetyValve.shared.toggle() }
                self?.close()
            }))
        return panel
    }()

    func show() {
        guard let view = panel.contentView, let screen = NSScreen.main else { return }
        let size = view.fittingSize, visible = screen.visibleFrame
        let origin = NSPoint(x: visible.maxX - size.width - Self.margin, y: visible.maxY - size.height - Self.margin)
        panel.setFrame(NSRect(origin: origin, size: size), display: true)
        panel.orderFrontRegardless()
    }

    private func close() { panel.orderOut(nil) }
}

private struct NoticeView: View {
    let keep: () -> Void
    let leave: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("notice.safeMode.title").font(.headline)
            Text("notice.safeMode.body").fixedSize(horizontal: false, vertical: true)
            HStack {
                Spacer()
                Button("notice.safeMode.leave", action: leave)
                Button("notice.safeMode.keep", action: keep)
            }
        }
        .padding(16)
        .frame(width: 380)
        .background(Color(nsColor: .windowBackgroundColor), in: RoundedRectangle(cornerRadius: 12))
    }
}
