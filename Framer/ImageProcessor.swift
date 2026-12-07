import Cocoa
import CoreGraphics
import ImageIO

enum FramerError: LocalizedError {
    case imageLoadFailed(url: URL)
    case contextCreationFailed
    case imageCreationFailed
    case encodingFailed
    case saveFailed(url: URL, error: Error)

    var errorDescription: String? {
        switch self {
        case .imageLoadFailed(let url):
            return "Failed to load image: \(url.lastPathComponent)"
        case .contextCreationFailed:
            return "Failed to create graphics context"
        case .imageCreationFailed:
            return "Failed to create result image"
        case .encodingFailed:
            return "Failed to encode image"
        case .saveFailed(let url, let error):
            return "Failed to save \(url.lastPathComponent): \(error.localizedDescription)"
        }
    }
}

struct ImageProcessor {

    static func borderedImage(
        from sourceURL: URL,
        resize: ResizeConfig,
        borderPx: Int,
        colorHex: String
    ) throws -> NSImage {
        let original = try loadCGImage(from: sourceURL)
        let resized = resizeIfNeeded(original, resize: resize)

        let frame = FrameCalculator.uniform(borderPx: borderPx)
        let newWidth = resized.width + frame.left + frame.right
        let newHeight = resized.height + frame.top + frame.bottom

        guard let colorSpace = resized.colorSpace else {
            throw FramerError.contextCreationFailed
        }

        let context = try createCanvasContext(width: newWidth, height: newHeight, colorSpace: colorSpace)
        drawBorderedImage(context: context, image: resized, frame: frame, borderColorHex: colorHex)

        guard let result = context.makeImage() else {
            throw FramerError.imageCreationFailed
        }
        return NSImage(cgImage: result, size: NSSize(width: newWidth, height: newHeight))
    }

    static func processImage(
        at sourceURL: URL,
        resize: ResizeConfig,
        borderPx: Int,
        colorHex: String,
        to destinationURL: URL
    ) throws {
        let original = try loadCGImage(from: sourceURL)
        let resized = resizeIfNeeded(original, resize: resize)

        let frame = FrameCalculator.uniform(borderPx: borderPx)
        let newWidth = resized.width + frame.left + frame.right
        let newHeight = resized.height + frame.top + frame.bottom

        guard let colorSpace = resized.colorSpace else {
            throw FramerError.contextCreationFailed
        }

        let context = try createCanvasContext(width: newWidth, height: newHeight, colorSpace: colorSpace)
        drawBorderedImage(context: context, image: resized, frame: frame, borderColorHex: colorHex)

        guard let result = context.makeImage() else {
            throw FramerError.imageCreationFailed
        }

        let data = try encode(result, fileExtension: destinationURL.pathExtension)
        do {
            try data.write(to: destinationURL)
        } catch {
            throw FramerError.saveFailed(url: destinationURL, error: error)
        }
    }

    static func finalSize(
        sourceWidth: Int,
        sourceHeight: Int,
        resize: ResizeConfig,
        borderPx: Int
    ) -> (width: Int, height: Int) {
        let (rw, rh) = resizedSize(width: sourceWidth, height: sourceHeight, resize: resize)
        return (rw + borderPx * 2, rh + borderPx * 2)
    }

    static func borderedURL(for sourceURL: URL) -> URL {
        let base = sourceURL.deletingPathExtension().lastPathComponent
        let ext = sourceURL.pathExtension
        return sourceURL.deletingLastPathComponent()
            .appendingPathComponent("\(base)_bordered.\(ext)")
    }

    static func pixelSize(at sourceURL: URL) -> (width: Int, height: Int)? {
        guard let cgImage = try? loadCGImage(from: sourceURL) else { return nil }
        return (cgImage.width, cgImage.height)
    }

    // MARK: - Resize

    private static func resizeIfNeeded(_ image: CGImage, resize: ResizeConfig) -> CGImage {
        let (targetW, targetH) = resizedSize(width: image.width, height: image.height, resize: resize)
        guard targetW != image.width || targetH != image.height else {
            return image
        }

        guard let colorSpace = image.colorSpace,
              let context = CGContext(
                data: nil,
                width: targetW,
                height: targetH,
                bitsPerComponent: 8,
                bytesPerRow: 0,
                space: colorSpace,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              ) else {
            return image
        }

        context.interpolationQuality = .high
        context.draw(image, in: CGRect(x: 0, y: 0, width: targetW, height: targetH))

        return context.makeImage() ?? image
    }

    private static func resizedSize(width: Int, height: Int, resize: ResizeConfig) -> (width: Int, height: Int) {
        guard resize.mode != .none, width > 0, height > 0 else {
            return (width, height)
        }

        let target = Double(resize.pixelsInt)
        let longEdge = Double(max(width, height))
        let shortEdge = Double(min(width, height))
        let reference = resize.mode == .longEdge ? longEdge : shortEdge

        guard reference > 0, reference > target else {
            return (width, height)
        }

        let scale = target / reference
        return (
            width: max(1, Int((Double(width) * scale).rounded())),
            height: max(1, Int((Double(height) * scale).rounded()))
        )
    }

    // MARK: - Private

    private static func loadCGImage(from url: URL) throws -> CGImage {
        guard let nsImage = NSImage(contentsOf: url),
              let tiffData = nsImage.tiffRepresentation,
              let bitmapRep = NSBitmapImageRep(data: tiffData),
              let cgImage = bitmapRep.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            throw FramerError.imageLoadFailed(url: url)
        }
        return cgImage
    }

    private static func createCanvasContext(
        width: Int,
        height: Int,
        colorSpace: CGColorSpace
    ) throws -> CGContext {
        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            throw FramerError.contextCreationFailed
        }
        return context
    }

    private static func drawBorderedImage(
        context: CGContext,
        image: CGImage,
        frame: FrameCalculator.Frame,
        borderColorHex: String
    ) {
        let canvasWidth = context.width
        let canvasHeight = context.height

        context.setFillColor(hexToCGColor(borderColorHex))
        context.fill(CGRect(x: 0, y: 0, width: canvasWidth, height: canvasHeight))

        let imageRect = CGRect(
            x: frame.left,
            y: frame.bottom,
            width: image.width,
            height: image.height
        )
        context.draw(image, in: imageRect)
    }

    private static func hexToCGColor(_ hex: String) -> CGColor {
        var sanitized = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        sanitized = sanitized.replacingOccurrences(of: "#", with: "")

        var rgb: UInt64 = 0
        Scanner(string: sanitized).scanHexInt64(&rgb)

        let r = CGFloat((rgb & 0xFF0000) >> 16) / 255.0
        let g = CGFloat((rgb & 0x00FF00) >> 8) / 255.0
        let b = CGFloat(rgb & 0x0000FF) / 255.0

        return CGColor(red: r, green: g, blue: b, alpha: 1.0)
    }

    private static func encode(_ cgImage: CGImage, fileExtension ext: String) throws -> Data {
        let rep = NSBitmapImageRep(cgImage: cgImage)
        let data: Data?
        switch ext.lowercased() {
        case "png":
            data = rep.representation(using: .png, properties: [:])
        case "tif", "tiff":
            data = rep.representation(using: .tiff, properties: [:])
        default:
            data = rep.representation(using: .jpeg, properties: [.compressionFactor: 0.95])
        }
        guard let output = data else {
            throw FramerError.encodingFailed
        }
        return output
    }
}
