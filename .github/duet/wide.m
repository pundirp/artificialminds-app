// wide.m: GitHub's own Mac only: a second, wide screen that exists for this job, made the main one. Usage: wide WIDTH HEIGHT
#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>
@interface CGVirtualDisplayDescriptor : NSObject
@property(retain) dispatch_queue_t queue; @property(retain) NSString *name; @property unsigned int maxPixelsWide, maxPixelsHigh, productID, vendorID, serialNum; @property CGSize sizeInMillimeters; @property(copy) void (^terminationHandler)(id, id);
@end
@interface CGVirtualDisplayMode : NSObject
- (instancetype)initWithWidth:(unsigned int)w height:(unsigned int)h refreshRate:(double)r;
@end
@interface CGVirtualDisplaySettings : NSObject
@property(retain) NSArray *modes; @property unsigned int hiDPI;
@end
@interface CGVirtualDisplay : NSObject
- (instancetype)initWithDescriptor:(id)d; - (BOOL)applySettings:(id)s; @property(readonly) unsigned int displayID;
@end
int main(int n, char **v) { @autoreleasepool {
    unsigned w = atoi(v[1]), h = atoi(v[2]);
    CGVirtualDisplayDescriptor *d = [NSClassFromString(@"CGVirtualDisplayDescriptor") new];
    d.queue = dispatch_get_global_queue(0, 0); d.name = @"Wide"; d.maxPixelsWide = w; d.maxPixelsHigh = h; d.productID = 0x1234; d.vendorID = 0x3456; d.serialNum = 1; d.sizeInMillimeters = CGSizeMake(w * 0.25, h * 0.25);
    CGVirtualDisplay *c = [[NSClassFromString(@"CGVirtualDisplay") alloc] initWithDescriptor:d];
    CGVirtualDisplaySettings *s = [NSClassFromString(@"CGVirtualDisplaySettings") new]; s.hiDPI = 0; s.modes = @[[[NSClassFromString(@"CGVirtualDisplayMode") alloc] initWithWidth:w height:h refreshRate:60]];
    BOOL ok = [c applySettings:s]; [NSThread sleepForTimeInterval:2];
    CGDirectDisplayID main = CGMainDisplayID(); CGDisplayConfigRef q;
    if (c.displayID && CGBeginDisplayConfiguration(&q) == 0) { CGConfigureDisplayOrigin(q, c.displayID, 0, 0); if (main != c.displayID) CGConfigureDisplayOrigin(q, main, (int)w, 0); CGCompleteDisplayConfiguration(q, kCGConfigureForSession); }
    CFArrayRef all = CGDisplayCopyAllDisplayModes(c.displayID, (__bridge CFDictionaryRef)@{(__bridge id)kCGDisplayShowDuplicateLowResolutionModes: @YES}); CGDisplayModeRef best = NULL;
    for (CFIndex i = 0; all && i < CFArrayGetCount(all); i++) { CGDisplayModeRef m = (CGDisplayModeRef)CFArrayGetValueAtIndex(all, i); if (!best || CGDisplayModeGetWidth(m) > CGDisplayModeGetWidth(best)) best = m; }
    if (best) CGDisplaySetDisplayMode(c.displayID, best, NULL);
    [NSThread sleepForTimeInterval:2]; CGRect b = CGDisplayBounds(CGMainDisplayID());
    printf("wide screen %s, id %u, main now %.0f x %.0f\n", ok ? "made" : "refused", c.displayID, b.size.width, b.size.height); fflush(stdout);
    [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:3000]]; (void)c;
} return 0; }
