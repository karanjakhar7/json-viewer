import AppKit
for n in [16,32,128,256,512] {
    for scale in [1,2] {
        let size = n*scale
        let b = NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:size,pixelsHigh:size,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep:b)
        let ctx = NSGraphicsContext.current!.cgContext
        ctx.scaleBy(x: CGFloat(size)/1024, y: CGFloat(size)/1024)
        let bg = NSBezierPath(roundedRect:NSRect(x:85,y:85,width:854,height:854),xRadius:195,yRadius:195)
        NSGradient(starting:NSColor(srgbRed:0.18,green:0.12,blue:0.51,alpha:1),ending:NSColor(srgbRed:0.44,green:0.32,blue:0.98,alpha:1))!.draw(in:bg,angle:70)
        ctx.setLineWidth(64)
        ctx.setLineCap(.round)
        ctx.setStrokeColor(NSColor.white.cgColor)
        for i in [0,1] {
            ctx.saveGState()
            if i==1 { ctx.translateBy(x:1024,y:0); ctx.scaleBy(x:-1,y:1) }
            ctx.move(to:CGPoint(x:355,y:755))
            ctx.addCurve(to:CGPoint(x:215,y:512),control1:CGPoint(x:210,y:755),control2:CGPoint(x:365,y:525))
            ctx.addCurve(to:CGPoint(x:355,y:269),control1:CGPoint(x:365,y:499),control2:CGPoint(x:210,y:269))
            ctx.strokePath()
            ctx.restoreGState()
        }
        ctx.setStrokeColor(NSColor(srgbRed:0.54,green:1,blue:0.91,alpha:1).cgColor)
        ctx.setLineWidth(52)
        ctx.strokeEllipse(in:CGRect(x:394,y:458,width:202,height:202))
        ctx.move(to:CGPoint(x:565,y:485))
        ctx.addLine(to:CGPoint(x:641,y:387))
        ctx.strokePath()
        NSGraphicsContext.restoreGraphicsState()
        let name="Viewer.iconset/icon_\(n)x\(n)"+(scale==2 ? "@2x":"")+".png"
        try b.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:name))
    }
}
