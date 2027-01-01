// Draws Resources/AppIcon.png from the dragon artwork. Run: swift scripts/make-icon.swift
import AppKit

let side: CGFloat = 1024
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1024, pixelsHigh: 1024, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
let context = NSGraphicsContext(bitmapImageRep: rep)!
NSGraphicsContext.current = context
context.imageInterpolation = .high

// Apple's icon grid: an 824 pt tile centred on the 1024 canvas.
let tile = NSRect(x: 100, y: 100, width: 824, height: 824)
let shape = NSBezierPath(roundedRect: tile, xRadius: 186, yRadius: 186)
NSGraphicsContext.saveGraphicsState()
let shadow = NSShadow(); shadow.shadowBlurRadius = 24; shadow.shadowOffset = NSSize(width: 0, height: -10); shadow.shadowColor = .black.withAlphaComponent(0.35); shadow.set()
NSColor(srgbRed: 0.13, green: 0.10, blue: 0.11, alpha: 1).setFill(); shape.fill()
NSGraphicsContext.restoreGraphicsState()

shape.addClip()
NSGradient(colors: [NSColor(srgbRed: 0.24, green: 0.15, blue: 0.15, alpha: 1), NSColor(srgbRed: 0.09, green: 0.07, blue: 0.09, alpha: 1)])!.draw(in: tile, angle: -90)

let art = NSImage(contentsOfFile: "Sources/Pyro/Art/flyUp.png")!
let height: CGFloat = 690, width = height * 415 / 498
art.draw(in: NSRect(x: tile.midX - width / 2, y: tile.midY - height / 2, width: width, height: height))
NSColor.white.withAlphaComponent(0.10).setStroke(); shape.lineWidth = 6; shape.stroke()

try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "Resources/AppIcon.png"))
