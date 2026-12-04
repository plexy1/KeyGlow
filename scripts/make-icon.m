// Renders the KeyGlow app icon (1024x1024 PNG): a dark key on a night-blue
// tile, with a faint glow coming up from under it.
#import <Cocoa/Cocoa.h>

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        if (argc < 2) { fprintf(stderr, "usage: make-icon out.png\n"); return 1; }
        const CGFloat S = 1024;
        NSBitmapImageRep *rep = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL
            pixelsWide:S pixelsHigh:S bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO
            colorSpaceName:NSDeviceRGBColorSpace bytesPerRow:0 bitsPerPixel:0];
        [NSGraphicsContext saveGraphicsState];
        NSGraphicsContext.currentContext = [NSGraphicsContext graphicsContextWithBitmapImageRep:rep];

        // Tile: macOS icon grid, 824pt square with continuous-ish corners.
        NSRect tile = NSMakeRect(100, 100, 824, 824);
        NSBezierPath *tilePath = [NSBezierPath bezierPathWithRoundedRect:tile xRadius:185 yRadius:185];
        NSShadow *drop = [NSShadow new];
        drop.shadowColor = [NSColor colorWithWhite:0 alpha:0.35];
        drop.shadowOffset = NSMakeSize(0, -12);
        drop.shadowBlurRadius = 24;
        [NSGraphicsContext saveGraphicsState];
        [drop set];
        [[NSColor blackColor] setFill];
        [tilePath fill];
        [NSGraphicsContext restoreGraphicsState];

        [NSGraphicsContext saveGraphicsState];
        [tilePath addClip];
        NSGradient *bg = [[NSGradient alloc] initWithStartingColor:[NSColor colorWithSRGBRed:0.11 green:0.13 blue:0.20 alpha:1]
                                                       endingColor:[NSColor colorWithSRGBRed:0.03 green:0.04 blue:0.07 alpha:1]];
        [bg drawInRect:tile angle:-90];

        // Glow spilling out from under the key.
        NSGradient *glow = [[NSGradient alloc] initWithColorsAndLocations:
            [NSColor colorWithSRGBRed:1.00 green:0.80 blue:0.45 alpha:0.55], 0.0,
            [NSColor colorWithSRGBRed:1.00 green:0.65 blue:0.30 alpha:0.18], 0.45,
            [NSColor colorWithSRGBRed:1.00 green:0.60 blue:0.25 alpha:0.0], 1.0, nil];
        [glow drawFromCenter:NSMakePoint(512, 470) radius:0 toCenter:NSMakePoint(512, 470) radius:380 options:0];

        // Key cap.
        NSRect key = NSMakeRect(292, 300, 440, 420);
        NSShadow *keyShadow = [NSShadow new];
        keyShadow.shadowColor = [NSColor colorWithSRGBRed:1 green:0.75 blue:0.4 alpha:0.6];
        keyShadow.shadowOffset = NSMakeSize(0, -6);
        keyShadow.shadowBlurRadius = 40;
        NSBezierPath *keyPath = [NSBezierPath bezierPathWithRoundedRect:key xRadius:70 yRadius:70];
        [NSGraphicsContext saveGraphicsState];
        [keyShadow set];
        [[NSColor colorWithSRGBRed:0.10 green:0.11 blue:0.14 alpha:1] setFill];
        [keyPath fill];
        [NSGraphicsContext restoreGraphicsState];
        NSGradient *cap = [[NSGradient alloc] initWithStartingColor:[NSColor colorWithSRGBRed:0.22 green:0.23 blue:0.28 alpha:1]
                                                        endingColor:[NSColor colorWithSRGBRed:0.12 green:0.13 blue:0.16 alpha:1]];
        [cap drawInBezierPath:keyPath angle:-90];
        [[NSColor colorWithWhite:1 alpha:0.10] setStroke];
        keyPath.lineWidth = 4;
        [keyPath stroke];

        // Dim backlit legend: a small sun with short rays.
        NSColor *legend = [NSColor colorWithSRGBRed:1.0 green:0.85 blue:0.60 alpha:0.95];
        NSShadow *legendGlow = [NSShadow new];
        legendGlow.shadowColor = [NSColor colorWithSRGBRed:1 green:0.75 blue:0.4 alpha:0.9];
        legendGlow.shadowBlurRadius = 18;
        legendGlow.shadowOffset = NSZeroSize;
        [legendGlow set];
        [legend set];
        NSPoint c = NSMakePoint(512, 520);
        [[NSBezierPath bezierPathWithOvalInRect:NSMakeRect(c.x - 44, c.y - 44, 88, 88)] fill];
        for (int i = 0; i < 8; i++) {
            double a = i * M_PI / 4;
            NSBezierPath *ray = [NSBezierPath bezierPath];
            ray.lineWidth = 22;
            ray.lineCapStyle = NSLineCapStyleRound;
            [ray moveToPoint:NSMakePoint(c.x + cos(a) * 82, c.y + sin(a) * 82)];
            [ray lineToPoint:NSMakePoint(c.x + cos(a) * 108, c.y + sin(a) * 108)];
            [ray stroke];
        }
        [NSGraphicsContext restoreGraphicsState];
        [NSGraphicsContext restoreGraphicsState];

        NSData *png = [rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
        [png writeToFile:@(argv[1]) atomically:YES];
    }
    return 0;
}
