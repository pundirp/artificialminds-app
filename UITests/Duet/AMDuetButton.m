// XCTest only, and only in Duet's walk (DUET_DIR set): the Home button pressed twice within a third of a second, as a reader does for the App Switcher.
#import <Foundation/Foundation.h>
#import <objc/message.h>
#import <objc/runtime.h>
@interface AMDuetButton : NSObject
@end
@implementation AMDuetButton
+ (NSString *)twice {
    if (![NSProcessInfo.processInfo.environment[@"DUET_DIR"] length]) return @"not here";
    id dev = ((id (*)(id, SEL))objc_msgSend)(NSClassFromString(@"XCUIDevice"), NSSelectorFromString(@"sharedDevice"));
    Class E = NSClassFromString(@"XCDeviceEvent"); SEL make = NSSelectorFromString(@"deviceEventWithPage:usage:duration:"), go = NSSelectorFromString(@"performDeviceEvent:error:");
    if (E && [E respondsToSelector:make] && [dev respondsToSelector:go]) {
        NSMutableString *t = [NSMutableString stringWithString:@"event"];
        for (int i = 0; i < 2; i++) {
            id e = ((id (*)(id, SEL, unsigned, unsigned, double))objc_msgSend)(E, make, 0x0C, 0x40, 0.04); NSError *err = nil; NSDate *d = [NSDate date];
            BOOL ok = ((BOOL (*)(id, SEL, id, NSError **))objc_msgSend)(dev, go, e, &err);
            [t appendFormat:@" %@ %.3f", ok ? @"ok" : err.localizedDescription, -d.timeIntervalSinceNow];
        }
        return t;
    }
    SEL press = NSSelectorFromString(@"pressButton:");
    for (int i = 0; i < 2; i++) ((void (*)(id, SEL, long long))objc_msgSend)(dev, press, 1);
    return @"two presses";
}
@end
