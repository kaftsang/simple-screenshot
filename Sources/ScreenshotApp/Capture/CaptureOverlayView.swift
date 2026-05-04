import AppKit
import Carbon
import UniformTypeIdentifiers

private enum OverlayStyle {
    static let scrim = NSColor(calibratedRed: 0.018, green: 0.02, blue: 0.024, alpha: 0.50)
    static let badgeFill = NSColor(calibratedRed: 0.045, green: 0.048, blue: 0.055, alpha: 0.78)
    static let badgeText = NSColor(calibratedRed: 0.965, green: 0.968, blue: 0.972, alpha: 1)
    static let panelFill = NSColor.windowBackgroundColor.withAlphaComponent(0.97)
    static let panelStroke = NSColor(calibratedRed: 0.11, green: 0.12, blue: 0.135, alpha: 0.18)
    static let buttonFill = NSColor.controlColor.withAlphaComponent(0.24)
    static let selectedFill = NSColor.controlAccentColor.withAlphaComponent(0.20)
    static let handleFill = NSColor(calibratedRed: 0.965, green: 0.968, blue: 0.972, alpha: 1)
    static let offWhiteSwatch = NSColor(calibratedRed: 0.965, green: 0.958, blue: 0.935, alpha: 1)
    static let inkSwatch = NSColor(calibratedRed: 0.075, green: 0.073, blue: 0.068, alpha: 1)
    static let tooltipFill = NSColor(calibratedRed: 0.052, green: 0.055, blue: 0.063, alpha: 0.90)
    static let tooltipText = NSColor(calibratedRed: 0.972, green: 0.974, blue: 0.978, alpha: 1)
}

@MainActor
final class CaptureOverlayView: NSView, NSTextFieldDelegate {
    var closeHandler: (() -> Void)?

    private enum DragMode {
        case none
        case creatingSelection
        case movingSelection(startRect: CGRect, startPoint: CGPoint)
        case resizingSelection(handle: ResizeHandle, startRect: CGRect, startPoint: CGPoint)
        case drawingAnnotation
        case movingAnnotation(index: Int, original: CaptureAnnotation, startPoint: CGPoint)
        case resizingAnnotation(index: Int, handle: ResizeHandle, original: CaptureAnnotation, startPoint: CGPoint)
        case movingLineEndpoint(index: Int, endpoint: LineEndpoint)
    }

    private let snapshot: ScreenSnapshot
    private let settings: AppSettings
    private let windowSelectionProvider = WindowSelectionProvider()
    private let renderer: CaptureResultRenderer
    private let sampler: PixelSampler?

    private var mousePoint: CGPoint = .zero
    private var preselectedRect: CGRect?
    private var selectionRect: CGRect?
    private var dragStart: CGPoint?
    private var isDraggingSelection = false
    private var isConfirmed = false
    private var dragMode: DragMode = .none

    private var activeTool: AnnotationTool = .rectangle
    private var annotations: [CaptureAnnotation] = []
    private var selectedAnnotationIndex: Int?
    private var draftAnnotation: CaptureAnnotation?
    private var toolbarButtons: [ToolbarButton] = []
    private var toolbarRect: CGRect = .zero
    private var styleButtons: [ToolbarButton] = []
    private var stylePanelRect: CGRect = .zero
    private var hoveredButtonTitle: String?
    private var hoveredButtonRect: CGRect?
    private var textField: NSTextField?
    private var textFieldOrigin: CGPoint = .zero
    private var textEditingIndex: Int?
    private var toastText: String?
    private var toastDeadline: Date?

    init(snapshot: ScreenSnapshot, settings: AppSettings) {
        self.snapshot = snapshot
        self.settings = settings
        renderer = CaptureResultRenderer(snapshot: snapshot)
        sampler = PixelSampler(cgImage: snapshot.cgImage, imageSize: snapshot.screen.frame.size)
        super.init(frame: CGRect(origin: .zero, size: snapshot.screen.frame.size))
        wantsLayer = true
        layer?.contentsGravity = .resize

        let globalMouse = NSEvent.mouseLocation
        mousePoint = CGPoint(
            x: globalMouse.x - snapshot.screen.frame.minX,
            y: globalMouse.y - snapshot.screen.frame.minY
        )
        preselectedRect = windowSelectionProvider.preselectedWindow(at: mousePoint, on: snapshot.screen)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var acceptsFirstResponder: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(
            rect: bounds,
            options: [.activeAlways, .mouseMoved, .enabledDuringMouseDrag, .inVisibleRect],
            owner: self,
            userInfo: nil
        ))
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == UInt16(kVK_Escape) {
            closeHandler?()
        } else if event.keyCode == UInt16(kVK_Delete) || event.keyCode == UInt16(kVK_ForwardDelete) {
            if let selectedAnnotationIndex, annotations.indices.contains(selectedAnnotationIndex) {
                annotations.remove(at: selectedAnnotationIndex)
                self.selectedAnnotationIndex = nil
            } else {
                _ = annotations.popLast()
            }
            needsDisplay = true
        } else {
            // Swallow unrelated keys while the full-screen overlay is active so macOS does not beep.
        }
    }

    override func mouseMoved(with event: NSEvent) {
        mousePoint = event.locationInWindow
        if !isConfirmed, !isDraggingSelection {
            preselectedRect = windowSelectionProvider.preselectedWindow(at: mousePoint, on: snapshot.screen)
            hoveredButtonTitle = nil
            hoveredButtonRect = nil
        } else {
            updateHoveredButton(at: mousePoint)
        }
        needsDisplay = true
    }

    override func mouseDown(with event: NSEvent) {
        let point = event.locationInWindow
        mousePoint = point

        if isConfirmed {
            if let button = styleButtons.first(where: { $0.rect.contains(point) }) {
                handleToolbarAction(button.action)
                return
            }
            if let button = toolbarButtons.first(where: { $0.rect.contains(point) }) {
                handleToolbarAction(button.action)
                return
            }
            if event.clickCount >= 2, let index = hitAnnotationIndex(at: point), annotations[index].tool == .text {
                selectedAnnotationIndex = index
                beginEditingTextAnnotation(at: index)
                return
            }
            if let lineHit = hitLineEndpoint(at: point) {
                selectedAnnotationIndex = lineHit.index
                dragMode = .movingLineEndpoint(index: lineHit.index, endpoint: lineHit.endpoint)
                return
            }
            if let resizeHit = hitAnnotationHandle(at: point) {
                selectedAnnotationIndex = resizeHit.index
                dragMode = .resizingAnnotation(index: resizeHit.index, handle: resizeHit.handle, original: annotations[resizeHit.index], startPoint: point)
                return
            }
            if let index = hitAnnotationIndex(at: point) {
                selectedAnnotationIndex = index
                activeTool = annotations[index].tool
                syncSettingsFromSelectedAnnotation()
                dragMode = .movingAnnotation(index: index, original: annotations[index], startPoint: point)
                needsDisplay = true
                return
            }
            if let selectionHit = hitSelectionHandle(at: point) {
                selectedAnnotationIndex = nil
                dragMode = .resizingSelection(handle: selectionHit, startRect: selectionRect ?? .zero, startPoint: point)
                return
            }
            if let selectionRect, isPointNearSelectionBorder(point, selectionRect) {
                selectedAnnotationIndex = nil
                dragMode = .movingSelection(startRect: selectionRect, startPoint: point)
                return
            }
            guard let selectionRect, selectionRect.contains(point) else { return }
            selectedAnnotationIndex = nil
            beginAnnotation(at: point)
            return
        }

        dragStart = point
        isDraggingSelection = false
        selectionRect = nil
        dragMode = .creatingSelection
    }

    override func rightMouseDown(with event: NSEvent) {
        closeHandler?()
    }

    override func mouseDragged(with event: NSEvent) {
        let point = event.locationInWindow
        mousePoint = point

        if isConfirmed {
            switch dragMode {
            case .drawingAnnotation:
                updateDraftAnnotation(to: point)
            case .movingAnnotation(let index, let original, let startPoint):
                guard annotations.indices.contains(index) else { return }
                annotations[index] = original.offsetBy(dx: point.x - startPoint.x, dy: point.y - startPoint.y)
            case .resizingAnnotation(let index, let handle, let original, let startPoint):
                guard annotations.indices.contains(index) else { return }
                annotations[index] = resized(annotation: original, handle: handle, startPoint: startPoint, currentPoint: point)
            case .movingLineEndpoint(let index, let endpoint):
                guard annotations.indices.contains(index) else { return }
                if endpoint == .start {
                    annotations[index].start = point
                } else {
                    annotations[index].end = point
                }
                annotations[index].rect = CGRect(
                    x: annotations[index].start.x,
                    y: annotations[index].start.y,
                    width: annotations[index].end.x - annotations[index].start.x,
                    height: annotations[index].end.y - annotations[index].start.y
                )
            case .movingSelection(let startRect, let startPoint):
                selectionRect = clamp(rect: startRect.offsetBy(dx: point.x - startPoint.x, dy: point.y - startPoint.y), inside: bounds)
            case .resizingSelection(let handle, let startRect, let startPoint):
                selectionRect = resized(rect: startRect, handle: handle, startPoint: startPoint, currentPoint: point).intersection(bounds)
            default:
                break
            }
            needsDisplay = true
            return
        }

        guard let start = dragStart else { return }
        let rect = CGRect(x: start.x, y: start.y, width: point.x - start.x, height: point.y - start.y).normalized
        if rect.width > 3 || rect.height > 3 {
            isDraggingSelection = true
            selectionRect = rect
            preselectedRect = nil
            needsDisplay = true
        }
    }

    override func mouseUp(with event: NSEvent) {
        let point = event.locationInWindow
        mousePoint = point

        if isConfirmed {
            commitDraftAnnotation()
            dragMode = .none
            return
        }

        if let selectionRect, selectionRect.width > 2, selectionRect.height > 2 {
            confirmSelection(selectionRect)
        } else if let preselectedRect {
            confirmSelection(preselectedRect)
        }

        dragStart = nil
        isDraggingSelection = false
        dragMode = .none
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        snapshot.image.draw(in: bounds)

        if let selectionRect, isConfirmed {
            drawDimmedOutside(selectionRect)
            drawSelectionBorder(selectionRect, color: .controlAccentColor, width: 2)
            drawSelectionHandles(selectionRect)
        } else if let rect = selectionRect ?? preselectedRect {
            drawSelectionBorder(rect, color: .controlAccentColor, width: 2)
            drawSizeBadge(for: rect)
        }

        for (index, annotation) in annotations.enumerated() {
            renderer.draw(annotation)
            if selectedAnnotationIndex == index {
                drawAnnotationSelection(annotation)
            }
        }
        if let draftAnnotation {
            renderer.draw(draftAnnotation)
        }

        if isConfirmed, let selectionRect {
            toolbarRect = calculateToolbarRect(for: selectionRect)
            toolbarButtons = makeToolbarButtons(in: toolbarRect)
            drawToolbar()
            stylePanelRect = calculateStylePanelRect(near: toolbarRect, selection: selectionRect)
            styleButtons = makeStyleButtons(in: stylePanelRect)
            drawStylePanel()
            drawHoverTooltipIfNeeded()
        } else {
            drawMouseInfo()
        }

        drawToastIfNeeded()
    }

    private func confirmSelection(_ rect: CGRect) {
        let clipped = rect.normalized.intersection(bounds).insetClampedBy(dx: 0, dy: 0)
        guard clipped.width > 2, clipped.height > 2 else { return }
        selectionRect = clipped
        isConfirmed = true
        needsDisplay = true
    }

    private func beginAnnotation(at point: CGPoint) {
        if activeTool == .text {
            addText(at: point)
            return
        }

        dragStart = point
        dragMode = .drawingAnnotation
        draftAnnotation = CaptureAnnotation(
            tool: activeTool,
            rect: CGRect(origin: point, size: .zero),
            start: point,
            end: point,
            color: settings.annotationColor,
            strokeWidth: settings.strokeWidth,
            text: nil,
            textSize: settings.textSize
        )
    }

    private func updateDraftAnnotation(to point: CGPoint) {
        guard var draft = draftAnnotation, let start = dragStart else { return }
        draft.end = point
        draft.rect = CGRect(x: start.x, y: start.y, width: point.x - start.x, height: point.y - start.y)
        draftAnnotation = draft
    }

    private func commitDraftAnnotation() {
        guard let draftAnnotation else { return }
        if draftAnnotation.rect.normalized.width > 2 || draftAnnotation.rect.normalized.height > 2 {
            annotations.append(draftAnnotation)
            selectedAnnotationIndex = annotations.count - 1
        }
        self.draftAnnotation = nil
        dragStart = nil
        needsDisplay = true
    }

    private func addText(at point: CGPoint) {
        commitTextField()
        let width: CGFloat = 260
        let height: CGFloat = max(30, settings.textSize + 12)
        var frame = CGRect(x: point.x, y: point.y, width: width, height: height)
        if frame.maxX > bounds.maxX { frame.origin.x = bounds.maxX - width - 8 }
        if frame.maxY > bounds.maxY { frame.origin.y = bounds.maxY - height - 8 }
        textFieldOrigin = CGPoint(x: frame.minX + 4, y: frame.minY + 6)

        let field = NSTextField(frame: frame)
        field.font = .systemFont(ofSize: settings.textSize, weight: .medium)
        field.textColor = settings.annotationColor
        field.backgroundColor = NSColor.textBackgroundColor.withAlphaComponent(0.92)
        field.isBordered = true
        field.focusRingType = .none
        field.delegate = self
        field.target = self
        field.action = #selector(textFieldReturnPressed(_:))
        addSubview(field)
        textField = field
        window?.makeFirstResponder(field)
    }

    @objc private func textFieldReturnPressed(_ sender: NSTextField) {
        commitTextField()
    }

    func controlTextDidEndEditing(_ obj: Notification) {
        commitTextField()
    }

    private func commitTextField() {
        guard let field = textField else { return }
        let value = field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        field.removeFromSuperview()
        textField = nil
        window?.makeFirstResponder(self)
        guard !value.isEmpty else { return }

        if let textEditingIndex, annotations.indices.contains(textEditingIndex) {
            annotations[textEditingIndex].start = textFieldOrigin
            annotations[textEditingIndex].end = textFieldOrigin
            annotations[textEditingIndex].rect = CGRect(origin: textFieldOrigin, size: CGSize(width: 1, height: 1))
            annotations[textEditingIndex].text = value
            annotations[textEditingIndex].color = settings.annotationColor
            annotations[textEditingIndex].textSize = settings.textSize
            selectedAnnotationIndex = textEditingIndex
            self.textEditingIndex = nil
        } else {
            annotations.append(CaptureAnnotation(
                tool: .text,
                rect: CGRect(origin: textFieldOrigin, size: CGSize(width: 1, height: 1)),
                start: textFieldOrigin,
                end: textFieldOrigin,
                color: settings.annotationColor,
                strokeWidth: settings.strokeWidth,
                text: value,
                textSize: settings.textSize
            ))
            selectedAnnotationIndex = annotations.count - 1
        }
        needsDisplay = true
    }

    private func handleToolbarAction(_ action: ToolbarAction) {
        switch action {
        case .tool(let tool):
            activeTool = tool
            commitTextField()
            selectedAnnotationIndex = nil
        case .copy:
            commitTextField()
            guard let image = renderedImage() else { return }
            renderer.copy(image: image)
            closeHandler?()
        case .save:
            commitTextField()
            guard let image = renderedImage() else { return }
            saveImageWithPanel(image)
        case .ocr:
            commitTextField()
            guard let image = renderedImage() else { return }
            showOCRResult(for: image)
        case .pin:
            commitTextField()
            guard let image = renderedImage() else { return }
            let controller = PinWindowController(image: image)
            PinnedWindows.shared.add(controller)
            controller.showWindow(nil)
            closeHandler?()
        case .styleColor(let color):
            settings.annotationColor = color
            applyStyleToSelected()
        case .styleWidth(let width):
            settings.strokeWidth = width
            applyStyleToSelected()
        case .styleTextSize(let size):
            settings.textSize = size
            applyStyleToSelected()
        }
        needsDisplay = true
    }

    private func renderedImage() -> NSImage? {
        guard let selectionRect else { return nil }
        return renderer.render(selection: selectionRect, annotations: annotations)
    }

    private func saveImageWithPanel(_ image: NSImage) {
        let panel = NSSavePanel()
        panel.directoryURL = settings.saveDirectory
        panel.nameFieldStringValue = defaultFilename()
        panel.allowedContentTypes = [.png]
        panel.canCreateDirectories = true
        window?.level = .normal
        let response = panel.runModal()
        window?.level = .screenSaver
        window?.makeKeyAndOrderFront(nil)
        window?.makeFirstResponder(self)
        guard response == .OK, let url = panel.url else { return }

        do {
            try renderer.save(image: image, to: url)
            closeHandler?()
        } catch {
            showToast("保存失败，请检查位置")
        }
    }

    private func showOCRResult(for image: NSImage) {
        let controller = OCRResultWindowController(text: "正在识别...")
        OCRResultWindows.shared.add(controller)
        controller.showWindow(nil)
        closeHandler?()

        OCRService.recognizeText(in: image) { text in
            controller.updateText(text)
        }
    }

    private func defaultFilename() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        return "Screenshot-\(formatter.string(from: Date())).png"
    }

    private func drawDimmedOutside(_ rect: CGRect) {
        OverlayStyle.scrim.setFill()
        NSBezierPath(rect: CGRect(x: 0, y: rect.maxY, width: bounds.width, height: bounds.height - rect.maxY)).fill()
        NSBezierPath(rect: CGRect(x: 0, y: 0, width: bounds.width, height: rect.minY)).fill()
        NSBezierPath(rect: CGRect(x: 0, y: rect.minY, width: rect.minX, height: rect.height)).fill()
        NSBezierPath(rect: CGRect(x: rect.maxX, y: rect.minY, width: bounds.width - rect.maxX, height: rect.height)).fill()
    }

    private func drawSelectionBorder(_ rect: CGRect, color: NSColor, width: CGFloat) {
        color.setStroke()
        let path = NSBezierPath(rect: rect)
        path.lineWidth = width
        path.stroke()
    }

    private func drawSelectionHandles(_ rect: CGRect) {
        for handle in ResizeHandle.allCases {
            drawHandle(in: handleRect(for: handle, in: rect))
        }
    }

    private func drawMouseInfo() {
        let sample = sampler?.sample(at: mousePoint)
        let coordinate = "x \(Int(mousePoint.x)), y \(Int(mousePoint.y))"
        let colorText = sample.map { "\($0.hex)  \($0.rgb)" } ?? "#------  RGB(-, -, -)"
        drawBadge(lines: [coordinate, colorText], near: mousePoint)
    }

    private func drawSizeBadge(for rect: CGRect) {
        drawBadge(lines: ["\(Int(rect.width)) × \(Int(rect.height))"], near: CGPoint(x: rect.maxX, y: rect.maxY))
    }

    private func drawBadge(lines: [String], near point: CGPoint) {
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedSystemFont(ofSize: 12, weight: .medium),
            .foregroundColor: OverlayStyle.badgeText
        ]
        let textWidth = lines.map { ($0 as NSString).size(withAttributes: attributes).width }.max() ?? 0
        let width = max(130, textWidth + 18)
        let height = CGFloat(lines.count) * 18 + 10
        var rect = CGRect(x: point.x + 14, y: point.y - height - 14, width: width, height: height)
        if rect.maxX > bounds.maxX { rect.origin.x = point.x - width - 14 }
        if rect.minY < bounds.minY { rect.origin.y = point.y + 14 }

        OverlayStyle.badgeFill.setFill()
        NSBezierPath(roundedRect: rect, xRadius: 6, yRadius: 6).fill()
        for (index, line) in lines.enumerated() {
            (line as NSString).draw(
                at: CGPoint(x: rect.minX + 9, y: rect.maxY - 22 - CGFloat(index) * 18),
                withAttributes: attributes
            )
        }
    }

    private func calculateToolbarRect(for selection: CGRect) -> CGRect {
        let size = CGSize(width: 394, height: 38)
        let gap: CGFloat = 10
        let candidates = [
            CGRect(x: selection.minX, y: selection.minY - size.height - gap, width: size.width, height: size.height),
            CGRect(x: selection.minX, y: selection.maxY + gap, width: size.width, height: size.height),
            CGRect(x: selection.maxX + gap, y: selection.maxY - size.height, width: size.width, height: size.height),
            CGRect(x: selection.minX - size.width - gap, y: selection.maxY - size.height, width: size.width, height: size.height)
        ]

        if let fit = candidates.first(where: { bounds.contains($0) }) {
            return fit
        }

        return CGRect(
            x: min(max(8, selection.minX), bounds.width - size.width - 8),
            y: min(max(8, selection.minY - size.height - gap), bounds.height - size.height - 8),
            width: size.width,
            height: size.height
        )
    }

    private func makeToolbarButtons(in rect: CGRect) -> [ToolbarButton] {
        var buttons: [ToolbarButton] = []
        var x = rect.minX + 6
        let y = rect.minY + 5
        let height: CGFloat = 28

        func add(_ label: String, title: String, icon: SVGIcon? = nil, width: CGFloat = 32, action: ToolbarAction) {
            buttons.append(ToolbarButton(rect: CGRect(x: x, y: y, width: width, height: height), label: label, title: title, icon: icon, action: action))
            x += width + 4
        }

        for tool in AnnotationTool.allCases {
            add(tool.label, title: tool.title, icon: tool.icon, action: .tool(tool))
        }

        x += 10
        add("复制", title: "复制", icon: .copy, action: .copy)
        add("保存", title: "保存", icon: .save, action: .save)
        add("OCR", title: "识别文字", icon: .ocr, action: .ocr)
        add("Pin", title: "贴图", icon: .pin, action: .pin)

        return buttons
    }

    private func drawToolbar() {
        OverlayStyle.panelFill.setFill()
        NSBezierPath(roundedRect: toolbarRect, xRadius: 8, yRadius: 8).fill()
        OverlayStyle.panelStroke.setStroke()
        NSBezierPath(roundedRect: toolbarRect, xRadius: 8, yRadius: 8).stroke()

        let labelAttributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 13, weight: .medium),
            .foregroundColor: NSColor.labelColor
        ]

        for button in toolbarButtons {
            let isActive: Bool = {
                if case .tool(let tool) = button.action {
                    return tool == activeTool
                }
                return false
            }()

            if isActive {
                OverlayStyle.selectedFill.setFill()
            } else {
                OverlayStyle.buttonFill.setFill()
            }
            NSBezierPath(roundedRect: button.rect, xRadius: 6, yRadius: 6).fill()

            if let icon = button.icon {
                let iconSide: CGFloat = 27
                let iconRect = CGRect(
                    x: button.rect.midX - iconSide / 2,
                    y: button.rect.midY - iconSide / 2,
                    width: iconSide,
                    height: iconSide
                )
                icon.draw(in: iconRect, color: isActive ? NSColor.controlAccentColor : NSColor.labelColor)
            } else {
                let size = (button.label as NSString).size(withAttributes: labelAttributes)
                (button.label as NSString).draw(
                    at: CGPoint(x: button.rect.midX - size.width / 2, y: button.rect.midY - size.height / 2),
                    withAttributes: labelAttributes
                )
            }
        }
    }

    private func calculateStylePanelRect(near toolbar: CGRect, selection: CGRect) -> CGRect {
        let size = CGSize(width: 416, height: 40)
        let gap: CGFloat = 8
        let candidates = [
            CGRect(x: toolbar.minX, y: toolbar.minY - size.height - gap, width: size.width, height: size.height),
            CGRect(x: toolbar.minX, y: toolbar.maxY + gap, width: size.width, height: size.height),
            CGRect(x: toolbar.maxX + gap, y: toolbar.minY, width: size.width, height: size.height),
            CGRect(x: toolbar.minX - size.width - gap, y: toolbar.minY, width: size.width, height: size.height),
            CGRect(x: selection.minX, y: selection.maxY + gap, width: size.width, height: size.height)
        ]
        if let fit = candidates.first(where: { bounds.contains($0) }) {
            return fit
        }
        return CGRect(
            x: min(max(8, toolbar.minX), bounds.width - size.width - 8),
            y: min(max(8, toolbar.maxY + gap), bounds.height - size.height - 8),
            width: size.width,
            height: size.height
        )
    }

    private func makeStyleButtons(in rect: CGRect) -> [ToolbarButton] {
        guard activeTool != .mosaic else { return [] }
        var buttons: [ToolbarButton] = []
        var x = rect.minX + 8
        let y = rect.minY + 7
        let height: CGFloat = 26

        let palette: [NSColor] = [.systemRed, .systemOrange, .systemYellow, .systemGreen, .systemBlue, .systemPurple, OverlayStyle.offWhiteSwatch, OverlayStyle.inkSwatch]
        for color in palette {
            buttons.append(ToolbarButton(rect: CGRect(x: x, y: y, width: 26, height: height), label: "", title: colorTitle(color), icon: nil, action: .styleColor(color)))
            x += 30
        }

        x += 8
        if activeTool == .text {
            for size in [14, 18, 24, 32] as [CGFloat] {
                buttons.append(ToolbarButton(rect: CGRect(x: x, y: y, width: 34, height: height), label: "\(Int(size))", title: "字号 \(Int(size))", icon: nil, action: .styleTextSize(size)))
                x += 38
            }
        } else {
            for width in [2, 3, 5, 8] as [CGFloat] {
                buttons.append(ToolbarButton(rect: CGRect(x: x, y: y, width: 34, height: height), label: "\(Int(width))", title: "线宽 \(Int(width))", icon: nil, action: .styleWidth(width)))
                x += 38
            }
        }

        return buttons
    }

    private func hitAnnotationIndex(at point: CGPoint) -> Int? {
        for index in annotations.indices.reversed() {
            let annotation = annotations[index]
            switch annotation.tool {
            case .line, .arrow:
                if distance(point, toLineFrom: annotation.start, to: annotation.end) <= max(8, annotation.strokeWidth + 5) {
                    return index
                }
            case .ellipse:
                if annotation.normalizedBounds.insetBy(dx: -8, dy: -8).contains(point) {
                    return index
                }
            default:
                if annotation.normalizedBounds.insetBy(dx: -8, dy: -8).contains(point) {
                    return index
                }
            }
        }
        return nil
    }

    private func hitAnnotationHandle(at point: CGPoint) -> (index: Int, handle: ResizeHandle)? {
        for index in annotations.indices.reversed() {
            let annotation = annotations[index]
            guard ![AnnotationTool.line, .arrow].contains(annotation.tool) else { continue }
            for handle in ResizeHandle.allCases where handleRect(for: handle, in: annotation.normalizedBounds).contains(point) {
                return (index, handle)
            }
        }
        return nil
    }

    private func hitLineEndpoint(at point: CGPoint) -> (index: Int, endpoint: LineEndpoint)? {
        for index in annotations.indices.reversed() {
            let annotation = annotations[index]
            guard annotation.tool == .line || annotation.tool == .arrow else { continue }
            if handleRect(centeredAt: annotation.start).contains(point) {
                return (index, .start)
            }
            if handleRect(centeredAt: annotation.end).contains(point) {
                return (index, .end)
            }
        }
        return nil
    }

    private func hitSelectionHandle(at point: CGPoint) -> ResizeHandle? {
        guard let selectionRect else { return nil }
        for handle in ResizeHandle.allCases where handleRect(for: handle, in: selectionRect).contains(point) {
            return handle
        }
        return nil
    }

    private func isPointNearSelectionBorder(_ point: CGPoint, _ rect: CGRect) -> Bool {
        rect.insetBy(dx: -6, dy: -6).contains(point) && !rect.insetBy(dx: 8, dy: 8).contains(point)
    }

    private func resized(annotation: CaptureAnnotation, handle: ResizeHandle, startPoint: CGPoint, currentPoint: CGPoint) -> CaptureAnnotation {
        var copy = annotation
        let newRect = resized(rect: annotation.normalizedBounds, handle: handle, startPoint: startPoint, currentPoint: currentPoint)
        copy.rect = newRect
        if annotation.tool == .text {
            let ratio = max(0.7, min(2.4, newRect.height / max(1, annotation.normalizedBounds.height)))
            copy.textSize = max(10, min(64, annotation.textSize * ratio))
            copy.start = CGPoint(x: newRect.minX + 6, y: newRect.minY + 5)
            copy.end = copy.start
        } else {
            copy.start = newRect.origin
            copy.end = CGPoint(x: newRect.maxX, y: newRect.maxY)
        }
        return copy
    }

    private func resized(rect: CGRect, handle: ResizeHandle, startPoint: CGPoint, currentPoint: CGPoint) -> CGRect {
        var minX = rect.minX
        var maxX = rect.maxX
        var minY = rect.minY
        var maxY = rect.maxY
        let dx = currentPoint.x - startPoint.x
        let dy = currentPoint.y - startPoint.y

        switch handle {
        case .topLeft:
            minX += dx
            maxY += dy
        case .top:
            maxY += dy
        case .topRight:
            maxX += dx
            maxY += dy
        case .right:
            maxX += dx
        case .bottomRight:
            maxX += dx
            minY += dy
        case .bottom:
            minY += dy
        case .bottomLeft:
            minX += dx
            minY += dy
        case .left:
            minX += dx
        }

        let normalized = CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY).normalized
        return normalized.width < 8 || normalized.height < 8 ? rect : normalized
    }

    private func clamp(rect: CGRect, inside bounds: CGRect) -> CGRect {
        var result = rect
        if result.minX < bounds.minX { result.origin.x = bounds.minX }
        if result.minY < bounds.minY { result.origin.y = bounds.minY }
        if result.maxX > bounds.maxX { result.origin.x = bounds.maxX - result.width }
        if result.maxY > bounds.maxY { result.origin.y = bounds.maxY - result.height }
        return result
    }

    private func drawAnnotationSelection(_ annotation: CaptureAnnotation) {
        let bounds = annotation.normalizedBounds
        NSColor.controlAccentColor.setStroke()
        let path = NSBezierPath(rect: bounds)
        path.lineWidth = 1
        path.setLineDash([4, 3], count: 2, phase: 0)
        path.stroke()

        if annotation.tool == .line || annotation.tool == .arrow {
            drawHandle(centeredAt: annotation.start)
            drawHandle(centeredAt: annotation.end)
        } else {
            for handle in ResizeHandle.allCases {
                drawHandle(in: handleRect(for: handle, in: bounds))
            }
        }
    }

    private func drawHandle(centeredAt point: CGPoint) {
        drawHandle(in: handleRect(centeredAt: point))
    }

    private func drawHandle(in rect: CGRect) {
        OverlayStyle.handleFill.setFill()
        NSBezierPath(roundedRect: rect, xRadius: 3, yRadius: 3).fill()
        NSColor.controlAccentColor.setStroke()
        NSBezierPath(roundedRect: rect, xRadius: 3, yRadius: 3).stroke()
    }

    private func handleRect(for handle: ResizeHandle, in rect: CGRect) -> CGRect {
        let point: CGPoint
        switch handle {
        case .topLeft:
            point = CGPoint(x: rect.minX, y: rect.maxY)
        case .top:
            point = CGPoint(x: rect.midX, y: rect.maxY)
        case .topRight:
            point = CGPoint(x: rect.maxX, y: rect.maxY)
        case .right:
            point = CGPoint(x: rect.maxX, y: rect.midY)
        case .bottomRight:
            point = CGPoint(x: rect.maxX, y: rect.minY)
        case .bottom:
            point = CGPoint(x: rect.midX, y: rect.minY)
        case .bottomLeft:
            point = CGPoint(x: rect.minX, y: rect.minY)
        case .left:
            point = CGPoint(x: rect.minX, y: rect.midY)
        }
        return handleRect(centeredAt: point)
    }

    private func handleRect(centeredAt point: CGPoint) -> CGRect {
        CGRect(x: point.x - 5, y: point.y - 5, width: 10, height: 10)
    }

    private func distance(_ point: CGPoint, toLineFrom start: CGPoint, to end: CGPoint) -> CGFloat {
        let dx = end.x - start.x
        let dy = end.y - start.y
        if dx == 0 && dy == 0 {
            return hypot(point.x - start.x, point.y - start.y)
        }
        let t = max(0, min(1, ((point.x - start.x) * dx + (point.y - start.y) * dy) / (dx * dx + dy * dy)))
        let projection = CGPoint(x: start.x + t * dx, y: start.y + t * dy)
        return hypot(point.x - projection.x, point.y - projection.y)
    }

    private func syncSettingsFromSelectedAnnotation() {
        guard let selectedAnnotationIndex, annotations.indices.contains(selectedAnnotationIndex) else { return }
        let annotation = annotations[selectedAnnotationIndex]
        settings.annotationColor = annotation.color
        settings.strokeWidth = annotation.strokeWidth
        settings.textSize = annotation.textSize
    }

    private func applyStyleToSelected() {
        guard let selectedAnnotationIndex, annotations.indices.contains(selectedAnnotationIndex) else { return }
        annotations[selectedAnnotationIndex].color = settings.annotationColor
        annotations[selectedAnnotationIndex].strokeWidth = settings.strokeWidth
        annotations[selectedAnnotationIndex].textSize = settings.textSize
    }

    private func beginEditingTextAnnotation(at index: Int) {
        guard annotations.indices.contains(index), annotations[index].tool == .text else { return }
        commitTextField()
        textEditingIndex = index
        syncSettingsFromSelectedAnnotation()
        let annotation = annotations[index]
        let text = annotation.text ?? ""
        let attributes: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: annotation.textSize, weight: .medium)]
        let size = (text as NSString).size(withAttributes: attributes)
        let frame = CGRect(x: annotation.start.x - 4, y: annotation.start.y - 6, width: max(220, size.width + 28), height: max(30, size.height + 12))

        let field = NSTextField(frame: frame)
        field.stringValue = text
        field.font = .systemFont(ofSize: annotation.textSize, weight: .medium)
        field.textColor = annotation.color
        field.backgroundColor = NSColor.textBackgroundColor.withAlphaComponent(0.94)
        field.isBordered = true
        field.focusRingType = .none
        field.delegate = self
        field.target = self
        field.action = #selector(textFieldReturnPressed(_:))
        addSubview(field)
        textField = field
        textFieldOrigin = annotation.start
        window?.makeFirstResponder(field)
        field.currentEditor()?.selectAll(nil)
    }

    private func drawStylePanel() {
        guard !styleButtons.isEmpty else { return }

        OverlayStyle.panelFill.setFill()
        NSBezierPath(roundedRect: stylePanelRect, xRadius: 8, yRadius: 8).fill()
        OverlayStyle.panelStroke.setStroke()
        NSBezierPath(roundedRect: stylePanelRect, xRadius: 8, yRadius: 8).stroke()

        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 12, weight: .medium),
            .foregroundColor: NSColor.labelColor
        ]

        for button in styleButtons {
            switch button.action {
            case .styleColor(let color):
                let selected = sameColor(color, settings.annotationColor)
                if selected {
                    NSColor.controlAccentColor.setStroke()
                    let path = NSBezierPath(ovalIn: button.rect.insetBy(dx: 1, dy: 1))
                    path.lineWidth = 2
                    path.stroke()
                }
                color.setFill()
                NSBezierPath(ovalIn: button.rect.insetBy(dx: 5, dy: 5)).fill()
                OverlayStyle.panelStroke.setStroke()
                NSBezierPath(ovalIn: button.rect.insetBy(dx: 5, dy: 5)).stroke()
            case .styleWidth(let width):
                drawStyleValueButton(button, selected: abs(settings.strokeWidth - width) < 0.5, attributes: attributes)
            case .styleTextSize(let size):
                drawStyleValueButton(button, selected: abs(settings.textSize - size) < 0.5, attributes: attributes)
            default:
                break
            }
        }
    }

    private func drawStyleValueButton(_ button: ToolbarButton, selected: Bool, attributes: [NSAttributedString.Key: Any]) {
        (selected ? NSColor.controlAccentColor.withAlphaComponent(0.22) : OverlayStyle.buttonFill).setFill()
        NSBezierPath(roundedRect: button.rect, xRadius: 6, yRadius: 6).fill()
        let size = (button.label as NSString).size(withAttributes: attributes)
        (button.label as NSString).draw(
            at: CGPoint(x: button.rect.midX - size.width / 2, y: button.rect.midY - size.height / 2),
            withAttributes: attributes
        )
    }

    private func sameColor(_ lhs: NSColor, _ rhs: NSColor) -> Bool {
        guard let l = lhs.usingColorSpace(.deviceRGB), let r = rhs.usingColorSpace(.deviceRGB) else {
            return false
        }
        return abs(l.redComponent - r.redComponent) < 0.02
            && abs(l.greenComponent - r.greenComponent) < 0.02
            && abs(l.blueComponent - r.blueComponent) < 0.02
    }

    private func updateHoveredButton(at point: CGPoint) {
        if let button = styleButtons.first(where: { $0.rect.contains(point) }) {
            hoveredButtonTitle = button.title
            hoveredButtonRect = button.rect
            return
        }
        if let button = toolbarButtons.first(where: { $0.rect.contains(point) }) {
            hoveredButtonTitle = button.title
            hoveredButtonRect = button.rect
            return
        }
        hoveredButtonTitle = nil
        hoveredButtonRect = nil
    }

    private func drawHoverTooltipIfNeeded() {
        guard let title = hoveredButtonTitle, let sourceRect = hoveredButtonRect else { return }
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 12, weight: .medium),
            .foregroundColor: OverlayStyle.tooltipText
        ]
        let textSize = (title as NSString).size(withAttributes: attributes)
        let width = ceil(textSize.width) + 18
        let height: CGFloat = 26
        let gap: CGFloat = 8
        var rect = CGRect(
            x: sourceRect.midX - width / 2,
            y: sourceRect.minY - height - gap,
            width: width,
            height: height
        )

        if rect.minY < bounds.minY {
            rect.origin.y = sourceRect.maxY + gap
        }
        rect.origin.x = min(max(8, rect.origin.x), bounds.maxX - width - 8)

        OverlayStyle.tooltipFill.setFill()
        NSBezierPath(roundedRect: rect, xRadius: 7, yRadius: 7).fill()
        (title as NSString).draw(
            at: CGPoint(x: rect.midX - textSize.width / 2, y: rect.midY - textSize.height / 2),
            withAttributes: attributes
        )
    }

    private func colorTitle(_ color: NSColor) -> String {
        if sameColor(color, .systemRed) { return "红色" }
        if sameColor(color, .systemOrange) { return "橙色" }
        if sameColor(color, .systemYellow) { return "黄色" }
        if sameColor(color, .systemGreen) { return "绿色" }
        if sameColor(color, .systemBlue) { return "蓝色" }
        if sameColor(color, .systemPurple) { return "紫色" }
        if sameColor(color, OverlayStyle.offWhiteSwatch) { return "浅色" }
        if sameColor(color, OverlayStyle.inkSwatch) { return "深色" }
        return "颜色"
    }

    private func showToast(_ text: String) {
        toastText = text
        toastDeadline = Date().addingTimeInterval(1.6)
        needsDisplay = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.7) { [weak self] in
            self?.needsDisplay = true
        }
    }

    private func drawToastIfNeeded() {
        guard let toastText, let toastDeadline, toastDeadline > Date() else {
            self.toastText = nil
            self.toastDeadline = nil
            return
        }
        drawBadge(lines: [toastText], near: CGPoint(x: bounds.midX - 80, y: bounds.midY + 60))
    }

    private func showMessage(_ title: String, text: String) {
        showToast("\(title)：\(text)")
    }
}
