import AppKit

enum AnnotationTool: String, CaseIterable {
    case rectangle
    case ellipse
    case arrow
    case line
    case mosaic
    case text

    var label: String {
        switch self {
        case .rectangle: "□"
        case .ellipse: "○"
        case .arrow: "↗"
        case .line: "/"
        case .mosaic: "▦"
        case .text: "T"
        }
    }

    var icon: SVGIcon {
        switch self {
        case .rectangle: .rectangle
        case .ellipse: .ellipse
        case .arrow: .arrow
        case .line: .line
        case .mosaic: .mosaic
        case .text: .text
        }
    }

    var title: String {
        switch self {
        case .rectangle: "方框"
        case .ellipse: "椭圆"
        case .arrow: "箭头"
        case .line: "直线"
        case .mosaic: "马赛克"
        case .text: "文字"
        }
    }
}

enum ToolbarAction {
    case copy
    case save
    case ocr
    case pin
    case tool(AnnotationTool)
    case styleColor(NSColor)
    case styleWidth(CGFloat)
    case styleTextSize(CGFloat)
}

struct ToolbarButton {
    var rect: CGRect
    var label: String
    var title: String
    var icon: SVGIcon?
    var action: ToolbarAction
}

struct CaptureAnnotation {
    var tool: AnnotationTool
    var rect: CGRect
    var start: CGPoint
    var end: CGPoint
    var color: NSColor
    var strokeWidth: CGFloat
    var text: String?
    var textSize: CGFloat
}

enum ResizeHandle: CaseIterable {
    case topLeft
    case top
    case topRight
    case right
    case bottomRight
    case bottom
    case bottomLeft
    case left
}

enum LineEndpoint {
    case start
    case end
}

extension CaptureAnnotation {
    var normalizedBounds: CGRect {
        switch tool {
        case .line, .arrow:
            return CGRect(
                x: min(start.x, end.x),
                y: min(start.y, end.y),
                width: abs(end.x - start.x),
                height: abs(end.y - start.y)
            ).insetBy(dx: -max(8, strokeWidth * 2), dy: -max(8, strokeWidth * 2))
        case .text:
            let attributes: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: textSize, weight: .medium)
            ]
            let size = ((text ?? "") as NSString).size(withAttributes: attributes)
            return CGRect(x: start.x, y: start.y, width: max(24, size.width), height: max(20, size.height)).insetBy(dx: -6, dy: -5)
        default:
            return rect.normalized
        }
    }

    func offsetBy(dx: CGFloat, dy: CGFloat) -> CaptureAnnotation {
        var copy = self
        copy.rect = rect.offsetBy(dx: dx, dy: dy)
        copy.start = CGPoint(x: start.x + dx, y: start.y + dy)
        copy.end = CGPoint(x: end.x + dx, y: end.y + dy)
        return copy
    }
}

extension CGRect {
    var normalized: CGRect {
        CGRect(
            x: min(minX, maxX),
            y: min(minY, maxY),
            width: abs(width),
            height: abs(height)
        )
    }

    func insetClampedBy(dx: CGFloat, dy: CGFloat) -> CGRect {
        let inset = insetBy(dx: dx, dy: dy)
        guard inset.width > 0, inset.height > 0 else { return self }
        return inset
    }
}
