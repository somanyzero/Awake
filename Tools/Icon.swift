import AppKit
let out = URL(fileURLWithPath: "build/Awake.iconset")
try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
for points in [16,32,128,256,512] {
    for scale in [1,2] {
        let pixels = points * scale
        let image = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        let ctx = NSGraphicsContext(bitmapImageRep: image)!
        NSGraphicsContext.current = ctx
        ctx.cgContext.scaleBy(x: CGFloat(pixels)/1024, y: CGFloat(pixels)/1024)
        let base = NSBezierPath(roundedRect: NSRect(x: 70,y: 70,width: 884,height: 884), xRadius: 204,yRadius: 204)
        NSGradient(starting: NSColor(srgbRed: 0.045,green: 0.06,blue: 0.12,alpha: 1), ending: NSColor(srgbRed: 0.19,green: 0.27,blue: 0.46,alpha: 1))!.draw(in: base, angle: 90)
        NSColor(srgbRed: 1,green: 0.78,blue: 0.44,alpha: 1).setFill()
        NSBezierPath(ovalIn: NSRect(x: 328,y: 482,width: 368,height: 368)).fill()
        NSColor.white.setFill()
        let cup = NSBezierPath()
        cup.move(to: NSPoint(x: 252,y: 551))
        cup.line(to: NSPoint(x: 708,y: 551))
        cup.curve(to: NSPoint(x: 252,y: 551),controlPoint1: NSPoint(x: 708,y: 204),controlPoint2: NSPoint(x: 252,y: 204))
        cup.fill()
        let handle = NSBezierPath(ovalIn: NSRect(x: 612,y: 389,width: 164,height: 138))
        NSColor.white.setStroke()
        handle.lineWidth=44
        handle.stroke()
        NSBezierPath(roundedRect: NSRect(x: 232,y: 221,width: 512,height: 42), xRadius: 21,yRadius: 21).fill()
        NSGraphicsContext.restoreGraphicsState()
        let name = "icon_\(points)x\(points)" + (scale == 2 ? "@2x" : "") + ".png"
        try image.representation(using: .png, properties: [:])!.write(to: out.appendingPathComponent(name))
    }
}
