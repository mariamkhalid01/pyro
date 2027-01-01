import CoreGraphics

public enum WindowPlace: String, CaseIterable, Identifiable, Sendable {
    case left, right, top, bottom, topLeft, topRight, bottomLeft, bottomRight
    case leftThird, middleThird, rightThird, leftTwoThirds, rightTwoThirds, fill, center
    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .left: return "Left half"
        case .right: return "Right half"
        case .top: return "Top half"
        case .bottom: return "Bottom half"
        case .topLeft: return "Top left"
        case .topRight: return "Top right"
        case .bottomLeft: return "Bottom left"
        case .bottomRight: return "Bottom right"
        case .leftThird: return "Left third"
        case .middleThird: return "Middle third"
        case .rightThird: return "Right third"
        case .leftTwoThirds: return "Left ⅔"
        case .rightTwoThirds: return "Right ⅔"
        case .fill: return "Full screen"
        case .center: return "Centre"
        }
    }

    /// Position as fractions of the screen, measured from the top left. Nil for `center`, which keeps the window's size.
    public var unit: CGRect? {
        let t = 1.0 / 3
        switch self {
        case .left: return CGRect(x: 0, y: 0, width: 0.5, height: 1)
        case .right: return CGRect(x: 0.5, y: 0, width: 0.5, height: 1)
        case .top: return CGRect(x: 0, y: 0, width: 1, height: 0.5)
        case .bottom: return CGRect(x: 0, y: 0.5, width: 1, height: 0.5)
        case .topLeft: return CGRect(x: 0, y: 0, width: 0.5, height: 0.5)
        case .topRight: return CGRect(x: 0.5, y: 0, width: 0.5, height: 0.5)
        case .bottomLeft: return CGRect(x: 0, y: 0.5, width: 0.5, height: 0.5)
        case .bottomRight: return CGRect(x: 0.5, y: 0.5, width: 0.5, height: 0.5)
        case .leftThird: return CGRect(x: 0, y: 0, width: t, height: 1)
        case .middleThird: return CGRect(x: t, y: 0, width: t, height: 1)
        case .rightThird: return CGRect(x: 2 * t, y: 0, width: t, height: 1)
        case .leftTwoThirds: return CGRect(x: 0, y: 0, width: 2 * t, height: 1)
        case .rightTwoThirds: return CGRect(x: t, y: 0, width: 2 * t, height: 1)
        case .fill: return CGRect(x: 0, y: 0, width: 1, height: 1)
        case .center: return nil
        }
    }

    /// The new window frame. `screen` and `window` both have their origin at the top left.
    public func frame(in screen: CGRect, window: CGRect) -> CGRect {
        guard let u = unit else {
            let w = min(window.width, screen.width), h = min(window.height, screen.height)
            return CGRect(x: (screen.midX - w / 2).rounded(), y: (screen.midY - h / 2).rounded(), width: w, height: h)
        }
        // Round the edges, not the sizes, so neighbours always meet exactly.
        let x0 = (screen.minX + u.minX * screen.width).rounded(), x1 = (screen.minX + u.maxX * screen.width).rounded()
        let y0 = (screen.minY + u.minY * screen.height).rounded(), y1 = (screen.minY + u.maxY * screen.height).rounded()
        return CGRect(x: x0, y: y0, width: x1 - x0, height: y1 - y0)
    }

    /// AppKit measures up from the bottom of the main screen; the Accessibility API measures down from its top.
    public static func flip(_ r: CGRect, mainScreenHeight: CGFloat) -> CGRect {
        CGRect(x: r.minX, y: mainScreenHeight - r.maxY, width: r.width, height: r.height)
    }
}
