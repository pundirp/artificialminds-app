// XCTest only, and only in Duet's walk (DUET_DIR set): one swipe and one tap in a single event, so the tap comes a known
// time after the finger lifted. Two calls of XCTest's own cannot do that: half a second and more passes between them.
#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>
#import <objc/message.h>
#import <objc/runtime.h>
@interface AMDuetFinger : NSObject
@end
@implementation AMDuetFinger
/// Several fingers in one event that goes out at once, while the test goes on: each finger is a list of [seconds, x, y], the first where it
/// comes down, the last where it lifts. Points of the screen. "asked" when the event is on its way.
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
    id r = ((id (*)(id, SEL, NSString *, long long))objc_msgSend)([R alloc], make, @"fingers", side.longLongValue);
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
/// The methods of the event record, to learn how a screen is named (the open Duo has two).
+ (NSString *)words {
    NSMutableArray *a = [NSMutableArray array];
    for (NSString *n in @[@"XCSynthesizedEventRecord", @"XCPointerEventPath"]) { unsigned k = 0; Method *m = class_copyMethodList(NSClassFromString(n), &k); for (unsigned i = 0; i < k; i++) [a addObject:NSStringFromSelector(method_getName(m[i]))]; free(m); }
    return [a componentsJoinedByString:@" "];
}
@end
