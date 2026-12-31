// XCTest only, and only in Duet's walk (DUET_DIR set): one swipe and one tap in a single event, so the tap comes a known
// time after the finger lifted. Two calls of XCTest's own cannot do that: half a second and more passes between them.
#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>
#import <objc/message.h>
#import <objc/runtime.h>
@interface AMDuetFinger : NSObject
@end
static long long glass = -1;
@implementation AMDuetFinger
/// d: x, from, to, swipe (seconds), gap (seconds), tapX, tapY, hold (seconds). Points of the screen, portrait.
+ (NSString *)swipeThenTap:(NSDictionary *)d {
    if (![NSProcessInfo.processInfo.environment[@"DUET_DIR"] length]) return @"not here";
    Class P = NSClassFromString(@"XCPointerEventPath"), R = NSClassFromString(@"XCSynthesizedEventRecord");
    SEL begin = NSSelectorFromString(@"initForTouchAtPoint:offset:"), move = NSSelectorFromString(@"moveToPoint:atOffset:"), lift = NSSelectorFromString(@"liftUpAtOffset:");
    SEL make = NSSelectorFromString(@"initWithName:interfaceOrientation:"), add = NSSelectorFromString(@"addPointerEventPath:"), go = NSSelectorFromString(@"synthesizeWithError:");
    if (!P || !R || ![P instancesRespondToSelector:begin] || ![R instancesRespondToSelector:make]) return @"no such event here";
    double x = [d[@"x"] doubleValue], a = [d[@"from"] doubleValue], b = [d[@"to"] doubleValue], s = [d[@"swipe"] doubleValue], gap = [d[@"gap"] doubleValue], hold = [d[@"hold"] doubleValue];
    id one = ((id (*)(id, SEL, CGPoint, double))objc_msgSend)([P alloc], begin, CGPointMake(x, a), 0);
    int n = 8;
    for (int i = 1; i <= n; i++) ((void (*)(id, SEL, CGPoint, double))objc_msgSend)(one, move, CGPointMake(x, a + (b - a) * i / n), s * i / n);
    ((void (*)(id, SEL, double))objc_msgSend)(one, lift, s + 0.005);
    SEL press = NSSelectorFromString(@"pressDownAtOffset:");
    if (![P instancesRespondToSelector:press]) return @"no second touch here";
    double t = s + 0.005 + gap;
    ((void (*)(id, SEL, CGPoint, double))objc_msgSend)(one, move, CGPointMake([d[@"tapX"] doubleValue], [d[@"tapY"] doubleValue]), t - 0.002);
    ((void (*)(id, SEL, double))objc_msgSend)(one, press, t);
    ((void (*)(id, SEL, double))objc_msgSend)(one, lift, t + hold);
    id r = ((id (*)(id, SEL, NSString *, long long))objc_msgSend)([R alloc], make, @"swipe, then tap", 1);
    ((void (*)(id, SEL, id))objc_msgSend)(r, add, one);
    NSError *e = nil;
    if (![R instancesRespondToSelector:go]) {
        Class D = NSClassFromString(@"XCUIDevice");
        id dev = D ? ((id (*)(id, SEL))objc_msgSend)(D, NSSelectorFromString(@"sharedDevice")) : nil;
        SEL maker = NSSelectorFromString(@"eventSynthesizer"), send = NSSelectorFromString(@"synthesizeEvent:completion:");
        if (![dev respondsToSelector:maker]) return @"no way to send the event here";
        id synth = ((id (*)(id, SEL))objc_msgSend)(dev, maker);
        if (![synth respondsToSelector:send]) return @"no way to send the event here";
        __block int said = 0;
        ((void (*)(id, SEL, id, id))objc_msgSend)(synth, send, r, ^(BOOL yes, NSError *why) { said = yes ? 1 : 2; });
        NSDate *end = [NSDate dateWithTimeIntervalSinceNow:8];
        while (!said && end.timeIntervalSinceNow > 0) [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.02]];
        return said == 1 ? @"done" : said == 2 ? @"refused" : @"no answer";
    }
    BOOL ok = ((BOOL (*)(id, SEL, NSError **))objc_msgSend)(r, go, &e);
    return ok ? @"done" : [NSString stringWithFormat:@"refused: %@", e.localizedDescription];
}
/// One finger that comes down again and again, each time at its own second: a list of touches, each a list of [seconds, x, y]. In one path XCTest
/// keeps the time between two touches; between two paths it does not.
+ (NSString *)again:(NSArray *)all {
    if (![NSProcessInfo.processInfo.environment[@"DUET_DIR"] length]) return @"not here";
    Class P = NSClassFromString(@"XCPointerEventPath"), R = NSClassFromString(@"XCSynthesizedEventRecord"), D = NSClassFromString(@"XCUIDevice");
    id synth = ((id (*)(id, SEL))objc_msgSend)(((id (*)(id, SEL))objc_msgSend)(D, NSSelectorFromString(@"sharedDevice")), NSSelectorFromString(@"eventSynthesizer")), one = nil;
    SEL move = NSSelectorFromString(@"moveToPoint:atOffset:"), lift = NSSelectorFromString(@"liftUpAtOffset:"), down = NSSelectorFromString(@"pressDownAtOffset:");
    for (NSArray *f in all) {
        double t = [f[0][0] doubleValue]; CGPoint p = CGPointMake([f[0][1] doubleValue], [f[0][2] doubleValue]);
        if (!one) one = ((id (*)(id, SEL, CGPoint, double))objc_msgSend)([P alloc], NSSelectorFromString(@"initForTouchAtPoint:offset:"), p, t);
        else { ((void (*)(id, SEL, CGPoint, double))objc_msgSend)(one, move, p, t - 0.002); ((void (*)(id, SEL, double))objc_msgSend)(one, down, t); }
        for (NSUInteger i = 1; i < f.count; i++) ((void (*)(id, SEL, CGPoint, double))objc_msgSend)(one, move, CGPointMake([f[i][1] doubleValue], [f[i][2] doubleValue]), [f[i][0] doubleValue]);
        ((void (*)(id, SEL, double))objc_msgSend)(one, lift, [f.lastObject[0] doubleValue] + 0.004);
    }
    SEL two = NSSelectorFromString(@"initWithName:displayID:interfaceOrientation:");
    id r = glass >= 0 && [R instancesRespondToSelector:two] ? ((id (*)(id, SEL, NSString *, long long, long long))objc_msgSend)([R alloc], two, @"again", glass, 1) : ((id (*)(id, SEL, NSString *, long long))objc_msgSend)([R alloc], NSSelectorFromString(@"initWithName:interfaceOrientation:"), @"again", 1);
    ((void (*)(id, SEL, id))objc_msgSend)(r, NSSelectorFromString(@"addPointerEventPath:"), one);
    ((void (*)(id, SEL, id, id))objc_msgSend)(synth, NSSelectorFromString(@"synthesizeEvent:completion:"), r, ^(BOOL yes, NSError *why) { });
    return @"asked";
}
/// Several fingers in one event that goes out at once, while the test goes on: each finger is a list of [seconds, x, y], the first where it
/// comes down, the last where it lifts. Points of the screen. "asked" when the event is on its way.
+ (NSString *)fingers:(NSArray *)all { return [self fingers:all side:@1]; }
/// What this XCTest's event classes can do, for the log.
+ (NSString *)kinds {
    NSMutableString *t = [NSMutableString string];
    for (NSString *c in @[@"XCSynthesizedEventRecord", @"XCPointerEventPath"]) { unsigned n = 0; Method *m = class_copyMethodList(NSClassFromString(c), &n);
        [t appendFormat:@"%@: ", c]; for (unsigned i = 0; i < n; i++) [t appendFormat:@"%@ ", NSStringFromSelector(method_getName(m[i]))]; free(m); }
    return t;
}
/// The display that the next events go to, where the Duo has two. -1: XCTest's own choice.
+ (NSString *)signs { Method m = class_getInstanceMethod(NSClassFromString(@"XCSynthesizedEventRecord"), NSSelectorFromString(@"initWithName:displayID:interfaceOrientation:")); return m ? @(method_getTypeEncoding(m)) : @"none"; }
+ (void)glass:(NSNumber *)n { glass = n.longLongValue; }
+ (NSString *)fingers:(NSArray *)all side:(NSNumber *)side {
    if (![NSProcessInfo.processInfo.environment[@"DUET_DIR"] length]) return @"not here";
    Class P = NSClassFromString(@"XCPointerEventPath"), R = NSClassFromString(@"XCSynthesizedEventRecord"), D = NSClassFromString(@"XCUIDevice");
    SEL begin = NSSelectorFromString(@"initForTouchAtPoint:offset:"), move = NSSelectorFromString(@"moveToPoint:atOffset:"), lift = NSSelectorFromString(@"liftUpAtOffset:");
    SEL make = NSSelectorFromString(@"initWithName:interfaceOrientation:"), add = NSSelectorFromString(@"addPointerEventPath:");
    SEL maker = NSSelectorFromString(@"eventSynthesizer"), send = NSSelectorFromString(@"synthesizeEvent:completion:");
    if (!P || !R || !D || ![P instancesRespondToSelector:begin] || ![R instancesRespondToSelector:make]) return @"no such event here";
    id dev = ((id (*)(id, SEL))objc_msgSend)(D, NSSelectorFromString(@"sharedDevice"));
    if (![dev respondsToSelector:maker]) return @"no way to send the event here";
    id synth = ((id (*)(id, SEL))objc_msgSend)(dev, maker);
    if (![synth respondsToSelector:send]) return @"no way to send the event here";
    SEL two = NSSelectorFromString(@"initWithName:displayID:interfaceOrientation:");
    id r = glass >= 0 && [R instancesRespondToSelector:two] ? ((id (*)(id, SEL, NSString *, long long, long long))objc_msgSend)([R alloc], two, @"fingers", glass, side.longLongValue)
        : ((id (*)(id, SEL, NSString *, long long))objc_msgSend)([R alloc], make, @"fingers", side.longLongValue);
    for (NSArray *f in all) {
        NSArray *a = f.firstObject, *z = f.lastObject;
        id one = ((id (*)(id, SEL, CGPoint, double))objc_msgSend)([P alloc], begin, CGPointMake([a[1] doubleValue], [a[2] doubleValue]), [a[0] doubleValue]);
        for (NSUInteger i = 1; i < f.count; i++) ((void (*)(id, SEL, CGPoint, double))objc_msgSend)(one, move, CGPointMake([f[i][1] doubleValue], [f[i][2] doubleValue]), [f[i][0] doubleValue]);
        ((void (*)(id, SEL, double))objc_msgSend)(one, lift, [z[0] doubleValue] + 0.004);
        ((void (*)(id, SEL, id))objc_msgSend)(r, add, one);
    }
    ((void (*)(id, SEL, id, id))objc_msgSend)(synth, send, r, ^(BOOL yes, NSError *why) { });
    return @"asked";
}
@end
