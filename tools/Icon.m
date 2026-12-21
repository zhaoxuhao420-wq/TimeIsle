#import <Cocoa/Cocoa.h>
int main(void) {
    @autoreleasepool {
        NSMutableData *d = [NSMutableData dataWithBytes:"icns    " length:8];
        for (int side = 32; side <= 256; side *= 2) {
            if (side == 64)
                continue;
            NSBitmapImageRep *rep = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL
                                                                            pixelsWide:side
                                                                            pixelsHigh:side
                                                                         bitsPerSample:8
                                                                       samplesPerPixel:4
                                                                              hasAlpha:YES
                                                                              isPlanar:NO
                                                                        colorSpaceName:NSDeviceRGBColorSpace
                                                                           bytesPerRow:0
                                                                          bitsPerPixel:0];
            NSGraphicsContext.currentContext = [NSGraphicsContext graphicsContextWithBitmapImageRep:rep];
            CGContextRef c = NSGraphicsContext.currentContext.CGContext;
            CGContextScaleCTM(c, side / 256., side / 256.);
            NSBezierPath *p = [NSBezierPath bezierPathWithRoundedRect:NSMakeRect(22, 22, 212, 212)
                                                              xRadius:49
                                                              yRadius:49];
            [[NSColor colorWithSRGBRed:.065 green:.085 blue:.099 alpha:1] setFill];
            [p fill];
            [[NSColor colorWithSRGBRed:.18 green:.26 blue:.28 alpha:1] setStroke];
            p.lineWidth = 3;
            [p stroke];
            CGContextSetRGBStrokeColor(c, .47, .94, .77, 1);
            CGContextSetLineWidth(c, 15);
            CGContextSetLineCap(c, kCGLineCapRound);
            CGContextAddArc(c, 128, 128, 70, M_PI * .49, M_PI * .19, 0);
            CGContextStrokePath(c);
            CGContextSetRGBStrokeColor(c, 1, 1, 1, 1);
            CGContextMoveToPoint(c, 128, 163);
            CGContextAddLineToPoint(c, 128, 128);
            CGContextStrokePath(c);
            CGContextMoveToPoint(c, 128, 128);
            CGContextAddLineToPoint(c, 158, 113);
            CGContextStrokePath(c);
            CGContextSetRGBFillColor(c, 1, .68, .35, 1);
            CGContextFillEllipseInRect(c, NSMakeRect(151, 178, 19, 19));
            NSData *png = [rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
            [d appendBytes:side == 32 ? "icp5" : side == 128 ? "ic07" : "ic08" length:4];
            uint32_t length = htonl(png.length + 8);
            [d appendBytes:&length length:4];
            [d appendData:png];
            NSGraphicsContext.currentContext = nil;
        }
        uint32_t length = htonl(d.length);
        [d replaceBytesInRange:NSMakeRange(4, 4) withBytes:&length];
        [d writeToFile:@"src/Island.icns" atomically:YES];
    }
}
