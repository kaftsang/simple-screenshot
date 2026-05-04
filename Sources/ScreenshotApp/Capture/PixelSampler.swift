import AppKit

final class PixelSampler {
    private let bitmap: NSBitmapImageRep
    private let imageSize: CGSize

    init?(cgImage: CGImage, imageSize: CGSize) {
        bitmap = NSBitmapImageRep(cgImage: cgImage)
        self.imageSize = imageSize
    }

    func sample(at point: CGPoint) -> (hex: String, rgb: String, color: NSColor)? {
        guard imageSize.width > 0, imageSize.height > 0 else { return nil }
        let pixelX = Int((point.x / imageSize.width) * CGFloat(bitmap.pixelsWide))
        let pixelY = Int(((imageSize.height - point.y) / imageSize.height) * CGFloat(bitmap.pixelsHigh))
        guard pixelX >= 0, pixelY >= 0, pixelX < bitmap.pixelsWide, pixelY < bitmap.pixelsHigh else {
            return nil
        }

        guard let color = bitmap.colorAt(x: pixelX, y: pixelY)?.usingColorSpace(.deviceRGB) else {
            return nil
        }

        let red = Int(round(color.redComponent * 255))
        let green = Int(round(color.greenComponent * 255))
        let blue = Int(round(color.blueComponent * 255))
        let hex = String(format: "#%02X%02X%02X", red, green, blue)
        let rgb = "RGB(\(red), \(green), \(blue))"
        return (hex, rgb, color)
    }
}
