import AppKit

struct PositionStore {
    static func save(_ point: NSPoint) {
        UserDefaults.standard.set([Double(point.x), Double(point.y)], forKey: "dino.position.v3")
    }
    static func restore() -> NSPoint? {
        guard let values = UserDefaults.standard.array(forKey: "dino.position.v3") as? [Double], values.count == 2, values.allSatisfy({ $0.isFinite }) else { return nil }
        return NSPoint(x: values[0], y: values[1])
    }
    static func defaultOrigin(size: NSSize) -> NSPoint {
        guard let frame = (NSScreen.main ?? NSScreen.screens.first)?.visibleFrame else { return .zero }
        return NSPoint(x: frame.minX + 22, y: frame.minY + 20)
    }
    static func clamp(_ origin: NSPoint, size: NSSize) -> NSPoint {
        let center = NSPoint(x: origin.x + size.width / 2, y: origin.y + size.height / 2)
        let screens = NSScreen.screens
        guard let screen = screens.first(where: { $0.frame.contains(center) }) ?? screens.max(by: { overlap($0.frame, origin, size) < overlap($1.frame, origin, size) }), screens.contains(where: { overlap($0.frame, origin, size) > 0 }) else { return defaultOrigin(size: size) }
        let f = screen.visibleFrame
        return NSPoint(x: min(max(origin.x, f.minX), max(f.minX, f.maxX-size.width)), y: min(max(origin.y, f.minY), max(f.minY, f.maxY-size.height)))
    }
    private static func overlap(_ frame: NSRect, _ origin: NSPoint, _ size: NSSize) -> CGFloat {
        let r = frame.intersection(NSRect(origin: origin, size: size))
        return r.isNull ? 0 : r.width * r.height
    }
}
