import Foundation

enum ResizeMode: String, CaseIterable, Identifiable {
    case none
    case longEdge
    case shortEdge

    var id: String { rawValue }

    var label: String {
        switch self {
        case .none: return "None"
        case .longEdge: return "Long edge"
        case .shortEdge: return "Short edge"
        }
    }
}

struct ResizeConfig {
    var mode: ResizeMode = .longEdge
    var pixels: Double = 1080

    var pixelsInt: Int { Int(pixels.rounded()) }
}

struct BorderConfig {
    var borderPx: Double = 250.0
    var colorHex: String = "#FFFFFF"

    var borderPxInt: Int { Int(borderPx.rounded()) }
}
