import Foundation

struct FrameCalculator {

    struct Frame {
        let top: Int
        let bottom: Int
        let left: Int
        let right: Int
    }

    static func uniform(borderPx: Int) -> Frame {
        let px = max(0, borderPx)
        return Frame(top: px, bottom: px, left: px, right: px)
    }
}
