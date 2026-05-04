import AppKit
import CoreGraphics

struct ScreenSnapshot {
    var image: NSImage
    var cgImage: CGImage
    var screen: NSScreen
}

final class ScreenSnapshotProvider {
    func capture(screen: NSScreen) -> ScreenSnapshot? {
        let displayID = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID
            ?? CGMainDisplayID()
        guard let cgImage = CGDisplayCreateImage(displayID) else { return nil }
        let image = NSImage(cgImage: cgImage, size: screen.frame.size)
        return ScreenSnapshot(image: image, cgImage: cgImage, screen: screen)
    }
}
