import AppKit
import UniformTypeIdentifiers

@MainActor
final class CaptureResultRenderer {
    private let snapshot: ScreenSnapshot

    init(snapshot: ScreenSnapshot) {
        self.snapshot = snapshot
    }

    func render(selection: CGRect, annotations: [CaptureAnnotation]) -> NSImage {
        let output = NSImage(size: selection.size)
        output.lockFocus()

        snapshot.image.draw(
            in: CGRect(origin: .zero, size: selection.size),
            from: selection,
            operation: .copy,
            fraction: 1
        )

        let context = NSGraphicsContext.current?.cgContext
        context?.saveGState()
        context?.translateBy(x: -selection.minX, y: -selection.minY)
        for annotation in annotations {
            draw(annotation)
        }
        context?.restoreGState()

        output.unlockFocus()
        return output
    }

    func copy(image: NSImage) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.writeObjects([image])
    }

    func save(image: NSImage, directory: URL) throws -> URL {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        let filename = "Screenshot-\(formatter.string(from: Date())).png"
        let url = directory.appendingPathComponent(filename)
        try save(image: image, to: url)
        return url
    }

    func save(image: NSImage, to url: URL) throws {
        guard
            let tiff = image.tiffRepresentation,
            let bitmap = NSBitmapImageRep(data: tiff),
            let data = bitmap.representation(using: .png, properties: [:])
        else {
            throw CocoaError(.fileWriteUnknown)
        }

        try data.write(to: url)
    }

    static func cgImage(from image: NSImage) -> CGImage? {
        var rect = CGRect(origin: .zero, size: image.size)
        if let cgImage = image.cgImage(forProposedRect: &rect, context: nil, hints: nil) {
            return cgImage
        }
        guard let tiff = image.tiffRepresentation, let bitmap = NSBitmapImageRep(data: tiff) else {
            return nil
        }
        return bitmap.cgImage
    }

    func draw(_ annotation: CaptureAnnotation) {
        if annotation.tool == .mosaic {
            drawMosaic(in: annotation.rect.normalized)
            return
        }
        Self.drawVector(annotation)
    }

    static func drawVector(_ annotation: CaptureAnnotation) {
        let color = annotation.color
        let rect = annotation.rect.normalized
        color.setStroke()

        switch annotation.tool {
        case .rectangle:
            let path = NSBezierPath(rect: rect)
            path.lineWidth = annotation.strokeWidth
            path.stroke()
        case .ellipse:
            let path = NSBezierPath(ovalIn: rect)
            path.lineWidth = annotation.strokeWidth
            path.stroke()
        case .line:
            drawLine(from: annotation.start, to: annotation.end, color: color, width: annotation.strokeWidth, arrow: false)
        case .arrow:
            drawLine(from: annotation.start, to: annotation.end, color: color, width: annotation.strokeWidth, arrow: true)
        case .mosaic:
            break
        case .text:
            let attributes: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: annotation.textSize, weight: .medium),
                .foregroundColor: color
            ]
            (annotation.text ?? "").draw(at: annotation.start, withAttributes: attributes)
        }
    }

    private func drawMosaic(in rect: CGRect) {
        let clipped = rect.intersection(CGRect(origin: .zero, size: snapshot.image.size))
        guard clipped.width > 2, clipped.height > 2 else { return }

        let scale: CGFloat = 0.08
        let smallSize = CGSize(width: max(1, floor(clipped.width * scale)), height: max(1, floor(clipped.height * scale)))
        let tiny = NSImage(size: smallSize)
        tiny.lockFocus()
        snapshot.image.draw(
            in: CGRect(origin: .zero, size: smallSize),
            from: clipped,
            operation: .copy,
            fraction: 1
        )
        tiny.unlockFocus()

        let oldInterpolation = NSGraphicsContext.current?.imageInterpolation
        NSGraphicsContext.current?.imageInterpolation = .none
        tiny.draw(in: clipped, from: CGRect(origin: .zero, size: smallSize), operation: .copy, fraction: 1)
        NSGraphicsContext.current?.imageInterpolation = oldInterpolation ?? .default

        NSColor(calibratedRed: 0.08, green: 0.085, blue: 0.095, alpha: 0.10).setStroke()
        NSBezierPath(rect: clipped).stroke()
    }

    private static func drawLine(from start: CGPoint, to end: CGPoint, color: NSColor, width: CGFloat, arrow: Bool) {
        let path = NSBezierPath()
        path.move(to: start)
        path.line(to: end)
        path.lineWidth = width
        color.setStroke()
        path.stroke()

        guard arrow else { return }

        let angle = atan2(end.y - start.y, end.x - start.x)
        let length: CGFloat = max(10, width * 4)
        let spread: CGFloat = .pi / 7
        let p1 = CGPoint(x: end.x - cos(angle - spread) * length, y: end.y - sin(angle - spread) * length)
        let p2 = CGPoint(x: end.x - cos(angle + spread) * length, y: end.y - sin(angle + spread) * length)

        let arrowPath = NSBezierPath()
        arrowPath.move(to: end)
        arrowPath.line(to: p1)
        arrowPath.move(to: end)
        arrowPath.line(to: p2)
        arrowPath.lineWidth = width
        arrowPath.stroke()
    }

}
