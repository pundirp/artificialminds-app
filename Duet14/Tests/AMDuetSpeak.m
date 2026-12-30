// XCTest only. Asks the test system's own accessibility interface whether VoiceOver stops at a thing (the Accessibility
// Inspector's "element"), and for its traits. The attribute names are XCTest's own.
#import <Foundation/Foundation.h>
#import <dlfcn.h>
#import <objc/message.h>
@interface AMDuetSpeak : NSObject
@end
@implementation AMDuetSpeak
static id iface, isElement, traits;
static id symbol(const char *name) {
    void *p = dlsym(RTLD_DEFAULT, name);
    if (!p) {
        for (NSBundle *b in NSBundle.allFrameworks) {
            void *h = dlopen(b.executablePath.UTF8String, RTLD_LAZY);
            if (h && (p = dlsym(h, name))) break;
        }
    }
    return p ? (__bridge id)(*(void **)p) : nil;
}
/// "ready", or what is missing.
+ (NSString *)start {
    @try {
        id device = ((id (*)(id, SEL))objc_msgSend)(NSClassFromString(@"XCUIDevice"), NSSelectorFromString(@"sharedDevice"));
        iface = [device valueForKey:@"accessibilityInterface"];
        isElement = symbol("XC_kAXXCAttributeIsElement"); traits = symbol("XC_kAXXCAttributeTraits");
    } @catch (NSException *e) { return @"no interface"; }
    if (![iface respondsToSelector:NSSelectorFromString(@"attributesForElement:attributes:error:")]) return @"no method";
    return isElement ? (traits ? @"ready" : @"ready, no traits") : @"no attribute";
}
/// "E" (VoiceOver stops here) or "-", then the traits as a number; nil when there is no answer.
+ (NSString *)look:(id)snapshot {
    if (!iface || !isElement) return nil;
    @try {
        id element = [snapshot valueForKey:@"accessibilityElement"];
        if (!element) return nil;
        NSError *err = nil;
        NSDictionary *d = ((NSDictionary *(*)(id, SEL, id, id, NSError **))objc_msgSend)(iface, NSSelectorFromString(@"attributesForElement:attributes:error:"),
            element, traits ? @[isElement, traits] : @[isElement], &err);
        id v = d[isElement];
        if (!v) return nil;
        return [NSString stringWithFormat:@"%@%@", [v boolValue] ? @"E" : @"-", traits && d[traits] ? [NSString stringWithFormat:@"%llx", [d[traits] unsignedLongLongValue]] : @""];
    } @catch (NSException *e) { return nil; }
}
@end
