import AppKit

enum SVGIcon {
    case appStatus
    case rectangle
    case ellipse
    case arrow
    case line
    case mosaic
    case text
    case copy
    case save
    case ocr
    case pin

    var paths: [SVGIconPath] {
        switch self {
        case .appStatus:
            return [
                .init("M6.5 8.5 L6.5 7 C6.5 6.17 7.17 5.5 8 5.5 L9.5 5.5 M14.5 5.5 L16 5.5 C16.83 5.5 17.5 6.17 17.5 7 L17.5 8.5 M17.5 15.5 L17.5 17 C17.5 17.83 16.83 18.5 16 18.5 L14.5 18.5 M9.5 18.5 L8 18.5 C7.17 18.5 6.5 17.83 6.5 17 L6.5 15.5", lineWidth: 1.85),
                .init("M9.25 12 L14.75 12 M12 9.25 L12 14.75", lineWidth: 1.7),
                .init("M8.8 8.8 L15.2 8.8 L15.2 15.2 L8.8 15.2 Z", lineWidth: 1.35)
            ]
        case .rectangle:
            return [
                .init("M7.2 8 L16.8 8 C17.46 8 18 8.54 18 9.2 L18 14.8 C18 15.46 17.46 16 16.8 16 L7.2 16 C6.54 16 6 15.46 6 14.8 L6 9.2 C6 8.54 6.54 8 7.2 8 Z", lineWidth: 1.75),
                .init("M8.2 10 L15.8 10", lineWidth: 1.2)
            ]
        case .ellipse:
            return [
                .init("M6.7 12 C6.7 9.07 9.07 6.7 12 6.7 C14.93 6.7 17.3 9.07 17.3 12 C17.3 14.93 14.93 17.3 12 17.3 C9.07 17.3 6.7 14.93 6.7 12 Z", lineWidth: 1.75),
                .init("M9.2 9.9 C9.95 9.25 10.9 8.9 12 8.9", lineWidth: 1.2)
            ]
        case .arrow:
            return [
                .init("M7 17 L17 7", lineWidth: 2.05),
                .init("M11.2 7 L17 7 L17 12.8", lineWidth: 2.05)
            ]
        case .line:
            return [
                .init("M7 17 L17 7", lineWidth: 2.05),
                .init("M7 17 L8.8 17 M15.2 7 L17 7", lineWidth: 1.4)
            ]
        case .mosaic:
            return [
                .init("M6.5 6.5 L10.4 6.5 L10.4 10.4 L6.5 10.4 Z M13.6 6.5 L17.5 6.5 L17.5 10.4 L13.6 10.4 Z M6.5 13.6 L10.4 13.6 L10.4 17.5 L6.5 17.5 Z M13.6 13.6 L17.5 13.6 L17.5 17.5 L13.6 17.5 Z", lineWidth: 1.55),
                .init("M10.4 10.4 L13.6 10.4 L13.6 13.6 L10.4 13.6 Z", lineWidth: 1.55)
            ]
        case .text:
            return [
                .init("M7.2 7.6 L16.8 7.6 M12 7.6 L12 16.6 M9.5 16.6 L14.5 16.6", lineWidth: 1.85),
                .init("M8.1 7.6 L8.1 9.7 M15.9 7.6 L15.9 9.7", lineWidth: 1.4)
            ]
        case .copy:
            return [
                .init("M8.2 8.4 L14.7 8.4 C15.42 8.4 16 8.98 16 9.7 L16 17 C16 17.72 15.42 18.3 14.7 18.3 L8.2 18.3 C7.48 18.3 6.9 17.72 6.9 17 L6.9 9.7 C6.9 8.98 7.48 8.4 8.2 8.4 Z", lineWidth: 1.65),
                .init("M10.3 5.7 L16.1 5.7 C16.82 5.7 17.4 6.28 17.4 7 L17.4 14.6", lineWidth: 1.65)
            ]
        case .save:
            return [
                .init("M12 5.6 L12 13.4 M8.7 10.1 L12 13.4 L15.3 10.1", lineWidth: 1.95),
                .init("M7.1 16.3 L7.1 17.5 C7.1 18.22 7.68 18.8 8.4 18.8 L15.6 18.8 C16.32 18.8 16.9 18.22 16.9 17.5 L16.9 16.3", lineWidth: 1.65),
                .init("M8.5 15.5 L15.5 15.5", lineWidth: 1.45)
            ]
        case .ocr:
            return [
                .init("M7.2 9.2 L7.2 7.8 C7.2 7.47 7.47 7.2 7.8 7.2 L9.2 7.2 M14.8 7.2 L16.2 7.2 C16.53 7.2 16.8 7.47 16.8 7.8 L16.8 9.2 M7.2 14.8 L7.2 16.2 C7.2 16.53 7.47 16.8 7.8 16.8 L9.2 16.8 M14.8 16.8 L16.2 16.8 C16.53 16.8 16.8 16.53 16.8 16.2 L16.8 14.8", lineWidth: 1.65),
                .init("M9 10 L15 10 M9 12 L15 12 M10.3 14 L13.7 14", lineWidth: 1.45)
            ]
        case .pin:
            return [
                .init("M13.4 5.7 L18.3 10.6 L16.2 12.7 L17.55 16.55 L16.55 17.55 L12.7 16.2 L10.6 18.3 L5.7 13.4 L7.8 11.3 L6.45 7.45 L7.45 6.45 L11.3 7.8 Z", lineWidth: 1.65),
                .init("M10.3 13.7 L7 17", lineWidth: 1.7),
                .init("M10.6 9.4 L14.6 13.4", lineWidth: 1.25)
            ]
        }
    }

    func draw(in rect: CGRect, color: NSColor) {
        color.setStroke()
        for iconPath in paths {
            let path = SVGPathParser.parse(iconPath.data, in: rect)
            path.lineWidth = iconPath.lineWidth * min(rect.width, rect.height) / 24
            path.lineCapStyle = .round
            path.lineJoinStyle = .round
            path.stroke()
        }
    }

    func image(size: NSSize, color: NSColor = .labelColor, isTemplate: Bool = false) -> NSImage {
        let image = NSImage(size: size)
        image.lockFocus()
        draw(in: CGRect(origin: .zero, size: size), color: color)
        image.unlockFocus()
        image.isTemplate = isTemplate
        return image
    }
}

struct SVGIconPath {
    var data: String
    var lineWidth: CGFloat

    init(_ data: String, lineWidth: CGFloat) {
        self.data = data
        self.lineWidth = lineWidth
    }
}

private enum SVGPathParser {
    static func parse(_ data: String, in rect: CGRect) -> NSBezierPath {
        let tokens = tokenize(data)
        var index = 0
        var command: Character?
        let path = NSBezierPath()

        func hasNumber() -> Bool {
            guard index < tokens.count else { return false }
            return Double(tokens[index]) != nil
        }

        func nextNumber() -> CGFloat? {
            guard index < tokens.count, let value = Double(tokens[index]) else { return nil }
            index += 1
            return CGFloat(value)
        }

        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(
                x: rect.minX + rect.width * x / 24,
                y: rect.maxY - rect.height * y / 24
            )
        }

        while index < tokens.count {
            if let tokenCommand = tokens[index].first, tokenCommand.isLetter {
                command = tokenCommand
                index += 1
            }

            guard let command else { break }

            switch command {
            case "M":
                guard let x = nextNumber(), let y = nextNumber() else { return path }
                path.move(to: point(x, y))
                while hasNumber(), let x = nextNumber(), let y = nextNumber() {
                    path.line(to: point(x, y))
                }
            case "L":
                while hasNumber(), let x = nextNumber(), let y = nextNumber() {
                    path.line(to: point(x, y))
                }
            case "H":
                while hasNumber(), let x = nextNumber() {
                    let currentY = (rect.maxY - path.currentPoint.y) / rect.height * 24
                    path.line(to: point(x, currentY))
                }
            case "V":
                while hasNumber(), let y = nextNumber() {
                    let currentX = (path.currentPoint.x - rect.minX) / rect.width * 24
                    path.line(to: point(currentX, y))
                }
            case "C":
                while hasNumber(),
                      let x1 = nextNumber(), let y1 = nextNumber(),
                      let x2 = nextNumber(), let y2 = nextNumber(),
                      let x = nextNumber(), let y = nextNumber() {
                    path.curve(to: point(x, y), controlPoint1: point(x1, y1), controlPoint2: point(x2, y2))
                }
            case "Q":
                while hasNumber(),
                      let x1 = nextNumber(), let y1 = nextNumber(),
                      let x = nextNumber(), let y = nextNumber() {
                    let current = path.currentPoint
                    let control = point(x1, y1)
                    let end = point(x, y)
                    let c1 = CGPoint(x: current.x + (control.x - current.x) * 2 / 3, y: current.y + (control.y - current.y) * 2 / 3)
                    let c2 = CGPoint(x: end.x + (control.x - end.x) * 2 / 3, y: end.y + (control.y - end.y) * 2 / 3)
                    path.curve(to: end, controlPoint1: c1, controlPoint2: c2)
                }
            case "Z":
                path.close()
            default:
                return path
            }
        }

        return path
    }

    private static func tokenize(_ data: String) -> [String] {
        var tokens: [String] = []
        var current = ""

        func flush() {
            if !current.isEmpty {
                tokens.append(current)
                current = ""
            }
        }

        for character in data {
            if character.isLetter {
                flush()
                tokens.append(String(character))
            } else if character == "-" || character == "." || character.isNumber {
                current.append(character)
            } else {
                flush()
            }
        }
        flush()
        return tokens
    }
}
