import AppKit
import Carbon

@MainActor
final class CaptureOverlayWindow: NSWindow {
    private let onClose: () -> Void
    private var localKeyMonitor: Any?

    init(snapshot: ScreenSnapshot, settings: AppSettings, onClose: @escaping () -> Void) {
        self.onClose = onClose
        let frame = snapshot.screen.frame
        let overlayView = CaptureOverlayView(snapshot: snapshot, settings: settings)

        super.init(
            contentRect: frame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )

        isReleasedWhenClosed = false
        isOpaque = false
        backgroundColor = .clear
        level = .screenSaver
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        acceptsMouseMovedEvents = true
        contentView = overlayView
        overlayView.closeHandler = { [weak self] in
            self?.close()
        }
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }

    func show() {
        NSApp.activate(ignoringOtherApps: true)
        makeKeyAndOrderFront(nil)
        if let view = contentView {
            makeFirstResponder(view)
        }
        installEscapeMonitor()
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == UInt16(kVK_Escape) {
            close()
            return
        }
        super.keyDown(with: event)
    }

    override func sendEvent(_ event: NSEvent) {
        if event.type == .keyDown, event.keyCode == UInt16(kVK_Escape) {
            close()
            return
        }
        super.sendEvent(event)
    }

    override func close() {
        if let localKeyMonitor {
            NSEvent.removeMonitor(localKeyMonitor)
            self.localKeyMonitor = nil
        }
        onClose()
        super.close()
    }

    private func installEscapeMonitor() {
        localKeyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard event.keyCode == UInt16(kVK_Escape) else { return event }
            self?.close()
            return nil
        }
    }
}
