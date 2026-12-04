// Renders the installer window background (660x400 @2x): an arrow from the
// app icon to the Applications folder, with a one-line instruction.
#import <Cocoa/Cocoa.h>

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        if (argc < 2) { fprintf(stderr, "usage: make-dmg-background out.png\n"); return 1; }
        const CGFloat W = 660, H = 400, scale = 2;
        NSBitmapImageRep *rep = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL
            pixelsWide:W * scale pixelsHigh:H * scale bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO
            colorSpaceName:NSDeviceRGBColorSpace bytesPerRow:0 bitsPerPixel:0];
        rep.size = NSMakeSize(W, H);   // 144 dpi, so Finder shows it at 660x400 points
        [NSGraphicsContext saveGraphicsState];
        NSGraphicsContext.currentContext = [NSGraphicsContext graphicsContextWithBitmapImageRep:rep];

        NSGradient *bg = [[NSGradient alloc] initWithStartingColor:[NSColor colorWithSRGBRed:0.13 green:0.15 blue:0.22 alpha:1]
                                                       endingColor:[NSColor colorWithSRGBRed:0.05 green:0.06 blue:0.10 alpha:1]];
        [bg drawInRect:NSMakeRect(0, 0, W, H) angle:-90];

        NSMutableParagraphStyle *p = [NSMutableParagraphStyle new];
        p.alignment = NSTextAlignmentCenter;
        [@"Drag KeyGlow into Applications" drawInRect:NSMakeRect(0, H - 70, W, 34) withAttributes:@{
            NSFontAttributeName: [NSFont systemFontOfSize:22 weight:NSFontWeightSemibold],
            NSForegroundColorAttributeName: [NSColor colorWithSRGBRed:1 green:0.88 blue:0.70 alpha:1],
            NSParagraphStyleAttributeName: p }];
        [@"Then open it from Applications. It lives in your menu bar." drawInRect:NSMakeRect(0, 40, W, 22) withAttributes:@{
            NSFontAttributeName: [NSFont systemFontOfSize:13],
            NSForegroundColorAttributeName: [NSColor colorWithWhite:1 alpha:0.55],
            NSParagraphStyleAttributeName: p }];

        // Arrow between the two icons (icons sit at x=170 and x=490, y=200 from top).
        NSColor *arrow = [NSColor colorWithSRGBRed:1 green:0.80 blue:0.50 alpha:0.85];
        [arrow set];
        CGFloat y = H - 200;
        NSBezierPath *shaft = [NSBezierPath bezierPath];
        shaft.lineWidth = 6;
        shaft.lineCapStyle = NSLineCapStyleRound;
        [shaft moveToPoint:NSMakePoint(265, y)];
        [shaft lineToPoint:NSMakePoint(380, y)];
        [shaft stroke];
        NSBezierPath *head = [NSBezierPath bezierPath];
        [head moveToPoint:NSMakePoint(398, y)];
        [head lineToPoint:NSMakePoint(374, y + 16)];
        [head lineToPoint:NSMakePoint(374, y - 16)];
        [head closePath];
        [head fill];

        [NSGraphicsContext restoreGraphicsState];
        [[rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}] writeToFile:@(argv[1]) atomically:YES];
    }
    return 0;
}
