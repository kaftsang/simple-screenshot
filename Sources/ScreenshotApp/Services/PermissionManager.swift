import ApplicationServices
import CoreGraphics
import Foundation

@MainActor
final class PermissionManager: ObservableObject {
    @Published private(set) var refreshToken = UUID()

    var hasScreenCapturePermission: Bool {
        CGPreflightScreenCaptureAccess()
    }

    var hasAccessibilityPermission: Bool {
        AXIsProcessTrusted()
    }

    var hasRequiredPermissions: Bool {
        hasScreenCapturePermission && hasAccessibilityPermission
    }

    func requestScreenCapturePermission() {
        _ = CGRequestScreenCaptureAccess()
        refresh()
    }

    func requestAccessibilityPermission() {
        let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
        refresh()
    }

    func refresh() {
        refreshToken = UUID()
    }
}
