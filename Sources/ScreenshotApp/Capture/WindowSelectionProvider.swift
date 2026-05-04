import AppKit
import CoreGraphics

final class WindowSelectionProvider {
    func preselectedWindow(at localPoint: CGPoint, on screen: NSScreen) -> CGRect? {
        guard let windowInfo = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else {
            return nil
        }

        let currentPID = ProcessInfo.processInfo.processIdentifier

        for info in windowInfo {
            let layer = info[kCGWindowLayer as String] as? Int ?? 0
            let alpha = info[kCGWindowAlpha as String] as? Double ?? 1
            let ownerPID = info[kCGWindowOwnerPID as String] as? Int32 ?? 0
            guard layer == 0, alpha > 0.05, ownerPID != currentPID else { continue }

            guard
                let bounds = info[kCGWindowBounds as String] as? [String: Any],
                let x = bounds["X"] as? CGFloat,
                let y = bounds["Y"] as? CGFloat,
                let width = bounds["Width"] as? CGFloat,
                let height = bounds["Height"] as? CGFloat,
                width > 32,
                height > 32
            else {
                continue
            }

            let globalRect = CGRect(
                x: x,
                y: screen.frame.maxY - y - height,
                width: width,
                height: height
            )
            let localRect = CGRect(
                x: globalRect.minX - screen.frame.minX,
                y: globalRect.minY - screen.frame.minY,
                width: globalRect.width,
                height: globalRect.height
            )

            if CGRect(origin: .zero, size: screen.frame.size).intersects(localRect),
               localRect.contains(localPoint) {
                return localRect.intersection(CGRect(origin: .zero, size: screen.frame.size))
            }
        }

        return nil
    }
}
