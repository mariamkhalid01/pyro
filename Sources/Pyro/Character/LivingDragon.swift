import PyroCore
import SwiftUI

/// Pyro inside a window. He moves like the one on the desktop, and reacts when clicked.
struct LivingDragon: NSViewRepresentable {
    var pose = "idle"
    var outfit = Wardrobe.shared.worn
    /// Change this to make it jump for joy.
    var cheers = 0

    func makeCoordinator() -> Coordinator { Coordinator() }
    final class Coordinator { var cheers = 0 }

    func makeNSView(context: Context) -> DinoView {
        let v = DinoView(frame: .zero)
        v.setAccessibilityElement(false)
        context.coordinator.cheers = cheers
        return v
    }
    func updateNSView(_ v: DinoView, context: Context) {
        v.outfit = outfit
        v.fixedPose = pose
        if !v.isActive { v.setActive(true) }
        if context.coordinator.cheers != cheers { context.coordinator.cheers = cheers; v.react(.happy); v.sparkle() }
    }
    static func dismantleNSView(_ v: DinoView, coordinator: Coordinator) { v.setActive(false) }
}
