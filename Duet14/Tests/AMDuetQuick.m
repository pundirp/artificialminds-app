// XCTest only, and only in Duet's walk (DUET_DIR set): a page that never stops moving (the flicker experiment, a hero's
// drawing) makes XCTest wait up to 60 seconds before each tap. The walker waits for itself instead, as a reader does.
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
@interface AMDuetQuick : NSObject
@end
@implementation AMDuetQuick
+ (void)start {
    if (![NSProcessInfo.processInfo.environment[@"DUET_DIR"] length]) return;
    Class c = NSClassFromString(@"XCUIApplicationProcess");
    if (!c) return;
    Method a = class_getInstanceMethod(c, NSSelectorFromString(@"waitForQuiescenceIncludingAnimationsIdle:"));
    if (a) method_setImplementation(a, imp_implementationWithBlock(^(id me, BOOL x) { }));
    Method b = class_getInstanceMethod(c, NSSelectorFromString(@"waitForQuiescenceIncludingAnimationsIdle:isPreEvent:"));
    if (b) method_setImplementation(b, imp_implementationWithBlock(^(id me, BOOL x, BOOL y) { }));
}
@end
