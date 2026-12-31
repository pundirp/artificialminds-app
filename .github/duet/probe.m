// Put into the unchanged app at its start on a simulator alone (DYLD_INSERT_LIBRARIES): writes down, at each picture of the screen, where each
// scroll view stands, and when a finger comes down and lifts. It moves nothing. Lines:
//   S time id y length window-height inset-top inset-bottom width flags(t tracking, d dragging, g gliding, a animating, - none) on-screen class
//   E time phase x y     B time width height     G time milliseconds (the main thread was held)
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
static FILE *out; static NSHashTable *views; static CFTimeInterval looked, before; static CGSize bounds; static char KEY, LAST; static int next;
static void (*was)(id, SEL, UIEvent *);
static void sent(id me, SEL s, UIEvent *e) {
    if (e.type == UIEventTypeTouches) for (UITouch *t in e.allTouches) if (t.phase != UITouchPhaseStationary && t.phase != UITouchPhaseMoved) {
        CGPoint p = [t locationInView:nil]; fprintf(out, "E %.4f %ld %.1f %.1f\n", CACurrentMediaTime(), (long)t.phase, p.x, p.y); }
    was(me, s, e);
}
static void seek(UIView *v) { if ([v isKindOfClass:UIScrollView.class]) [views addObject:v]; for (UIView *c in v.subviews) seek(c); }
@interface AMDuetProbe : NSObject
@end
@implementation AMDuetProbe
- (void)tick:(CADisplayLink *)l {
    CFTimeInterval now = CACurrentMediaTime();
    if (before && now - before > 0.045) fprintf(out, "G %.4f %.0f\n", now, (now - before) * 1000);
    before = now;
    if (now - looked > 0.15) { looked = now;
        for (UIScene *s in UIApplication.sharedApplication.connectedScenes) if ([s isKindOfClass:UIWindowScene.class]) for (UIWindow *w in ((UIWindowScene *)s).windows) {
            if (w.isKeyWindow && !CGSizeEqualToSize(bounds, w.bounds.size)) { bounds = w.bounds.size; fprintf(out, "B %.4f %.0f %.0f\n", now, bounds.width, bounds.height); }
            seek(w); } }
    for (UIScrollView *v in views) {
        NSNumber *n = objc_getAssociatedObject(v, &KEY); if (!n) { n = @(++next); objc_setAssociatedObject(v, &KEY, n, OBJC_ASSOCIATION_RETAIN); }
        char f[8]; snprintf(f, 8, "%s%s%s", v.isTracking ? "t" : "", v.isDragging ? "d" : "", v.isDecelerating ? "g" : "");
        if (@available(iOS 17.4, *)) if (v.isScrollAnimating) strlcat(f, "a", 8);
        NSString *line = [NSString stringWithFormat:@"%.2f %.1f %.1f %.1f %.1f %.1f %s %d %s", v.contentOffset.y, v.contentSize.height, v.bounds.size.height, v.adjustedContentInset.top, v.adjustedContentInset.bottom, v.bounds.size.width, f[0] ? f : "-", v.window != nil, class_getName(v.class)];
        if ([line isEqualToString:objc_getAssociatedObject(v, &LAST)]) continue;
        objc_setAssociatedObject(v, &LAST, line, OBJC_ASSOCIATION_RETAIN);
        fprintf(out, "S %.4f %d %s\n", now, n.intValue, line.UTF8String);
    }
    fflush(out);
}
@end
__attribute__((constructor)) static void begin(void) {
    const char *p = getenv("DUET_PROBE"); if (!p) return;
    out = fopen(p, "a"); if (!out) return;
    fprintf(out, "N %.4f\n", CACurrentMediaTime()); fflush(out);
    views = [NSHashTable weakObjectsHashTable];
    [NSNotificationCenter.defaultCenter addObserverForName:UIApplicationDidFinishLaunchingNotification object:nil queue:nil usingBlock:^(NSNotification *n) {
        Class c = object_getClass(UIApplication.sharedApplication); Method m = class_getInstanceMethod(c, @selector(sendEvent:));
        was = (void *)method_getImplementation(m);
        if (!class_addMethod(c, @selector(sendEvent:), (IMP)sent, method_getTypeEncoding(m))) method_setImplementation(class_getInstanceMethod(c, @selector(sendEvent:)), (IMP)sent);
        static AMDuetProbe *one; one = [AMDuetProbe new];
        CADisplayLink *l = [CADisplayLink displayLinkWithTarget:one selector:@selector(tick:)];
        l.preferredFrameRateRange = CAFrameRateRangeMake(60, 120, 120);
        [l addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
    }];
}
