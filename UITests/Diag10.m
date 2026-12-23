// Temporary (walk3-1223-h10): two real fingers, to tell the tool's pinch from the app's zoom. Never merged.
#import <XCTest/XCTest.h>
#import <objc/message.h>
@interface Diag10Touch : NSObject
@end
@implementation Diag10Touch
+ (void)spread:(NSArray<NSNumber *> *)v {   // x, y, from, to, seconds
    CGFloat x = v[0].doubleValue, y = v[1].doubleValue, a = v[2].doubleValue, b = v[3].doubleValue; double s = v[4].doubleValue;
    Class P = NSClassFromString(@"XCPointerEventPath"), R = NSClassFromString(@"XCSynthesizedEventRecord");
    id rec = ((id(*)(id, SEL, id, NSInteger))objc_msgSend)([R alloc], NSSelectorFromString(@"initWithName:interfaceOrientation:"), @"spread", 1);
    for (int side = -1; side <= 1; side += 2) {
        id p = ((id(*)(id, SEL, CGPoint, double))objc_msgSend)([P alloc], NSSelectorFromString(@"initForTouchAtPoint:offset:"), CGPointMake(x + side * a, y), 0);
        int n = MAX(3, (int)round(s / 0.033));   // a sample every 33 ms, as the slow spread that worked had
        for (int i = 1; i <= n; i++)
            ((void(*)(id, SEL, CGPoint, double))objc_msgSend)(p, NSSelectorFromString(@"moveToPoint:atOffset:"), CGPointMake(x + side * (a + (b - a) * i / (double)n), y), 0.05 + s * i / (double)n);
        ((void(*)(id, SEL, double))objc_msgSend)(p, NSSelectorFromString(@"liftUpAtOffset:"), s + 0.15);
        ((void(*)(id, SEL, id))objc_msgSend)(rec, NSSelectorFromString(@"addPointerEventPath:"), p);
    }
    id synth = ((id(*)(id, SEL))objc_msgSend)(XCUIDevice.sharedDevice, NSSelectorFromString(@"eventSynthesizer"));
    dispatch_semaphore_t done = dispatch_semaphore_create(0);
    ((void(*)(id, SEL, id, id))objc_msgSend)(synth, NSSelectorFromString(@"synthesizeEvent:completion:"), rec, ^(BOOL ok, NSError *e) { NSLog(@"FINGER spread ok %d", ok); dispatch_semaphore_signal(done); });
    dispatch_semaphore_wait(done, dispatch_time(DISPATCH_TIME_NOW, 15 * NSEC_PER_SEC));
}
@end
