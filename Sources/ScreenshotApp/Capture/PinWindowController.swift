import AppKit
import Carbon

private enum PinWindowStyle {
    static let border = NSColor(calibratedRed: 0.10, green: 0.105, blue: 0.115, alpha: 0.22)
    static let closeFill = NSColor(calibratedRed: 0.055, green: 0.058, blue: 0.066, alpha: 0.62)
    static let closeGlyph = NSColor(calibratedRed: 0.965, green: 0.968, blue: 0.972, alpha: 1)
}

@MainActor
final class PinnedWindows {
    static let shared = PinnedWindows()
    private var controllers: [PinWindowController] = []

    func add(_ controller: PinWindowController) {
        controllers.append(controller)
        controller.window?.delegate = controller
    }

    fileprivate func remove(_ controller: PinWindowController) {
        controllers.removeAll { $0 === controller }
    }
}

@MainActor
final class PinWindowController: NSWindowController {
    init(image: NSImage) {
        let contentView = PinContentView(image: image)

        let size = image.size
        let window = NSWindow(
            contentRect: CGRect(origin: .zero, size: size),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        window.contentView = contentView
        window.backgroundColor = .clear
        window.isOpaque = false
        window.hasShadow = true
        window.isReleasedWhenClosed = false
        window.level = .floating
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        window.center()

        super.init(window: window)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

extension PinWindowController: NSWindowDelegate {
    func windowWillClose(_ notification: Notification) {
        PinnedWindows.shared.remove(self)
    }
}

final class PinContentView: NSView {
    private let image: NSImage
    private let closeSize: CGFloat = 22
    private var isHoveringClose = false

    init(image: NSImage) {
        self.image = image
        super.init(frame: CGRect(origin: .zero, size: image.size))
        wantsLayer = true
        layer?.borderWidth = 1
        layer?.borderColor = PinWindowStyle.border.cgColor
        layer?.backgroundColor = NSColor.clear.cgColor
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var acceptsFirstResponder: Bool { true }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
        true
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(
            rect: bounds,
            options: [.activeAlways, .mouseMoved, .mouseEnteredAndExited, .inVisibleRect],
            owner: self,
            userInfo: nil
        ))
    }

    override func mouseMoved(with event: NSEvent) {
        isHoveringClose = closeButtonRect.contains(event.locationInWindow)
        needsDisplay = true
    }

    override func mouseExited(with event: NSEvent) {
        isHoveringClose = false
        needsDisplay = true
    }

    override func mouseDown(with event: NSEvent) {
        if closeButtonRect.contains(event.locationInWindow) {
            window?.close()
            return
        }
        window?.performDrag(with: event)
    }

    override func rightMouseDown(with event: NSEvent) {
        window?.close()
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == UInt16(kVK_Escape) || event.keyCode == UInt16(kVK_Delete) {
            window?.close()
            return
        }
        super.keyDown(with: event)
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        image.draw(in: bounds, from: .zero, operation: .copy, fraction: 1)
        drawCloseButton()
    }

    private var closeButtonRect: CGRect {
        CGRect(x: bounds.maxX - closeSize - 6, y: bounds.maxY - closeSize - 6, width: closeSize, height: closeSize)
    }

    private func drawCloseButton() {
        let rect = closeButtonRect
        (isHoveringClose ? NSColor.systemRed : PinWindowStyle.closeFill).setFill()
        NSBezierPath(ovalIn: rect).fill()

        PinWindowStyle.closeGlyph.setStroke()
        let path = NSBezierPath()
        path.lineWidth = 2
        path.move(to: CGPoint(x: rect.minX + 7, y: rect.minY + 7))
        path.line(to: CGPoint(x: rect.maxX - 7, y: rect.maxY - 7))
        path.move(to: CGPoint(x: rect.maxX - 7, y: rect.minY + 7))
        path.line(to: CGPoint(x: rect.minX + 7, y: rect.maxY - 7))
        path.stroke()
    }
}
