import AppKit

@MainActor
final class CaptureSessionController {
    private let settings: AppSettings
    private let snapshotProvider = ScreenSnapshotProvider()
    private var overlayWindow: CaptureOverlayWindow?

    init(settings: AppSettings) {
        self.settings = settings
    }

    func start() {
        guard overlayWindow == nil else { return }

        let mouseLocation = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { $0.frame.contains(mouseLocation) } ?? NSScreen.main
        guard let screen, let snapshot = snapshotProvider.capture(screen: screen) else {
            NSSound.beep()
            return
        }

        let window = CaptureOverlayWindow(
            snapshot: snapshot,
            settings: settings,
            onClose: { [weak self] in
                self?.overlayWindow = nil
            }
        )
        overlayWindow = window
        window.show()
    }
}
