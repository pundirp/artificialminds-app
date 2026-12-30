// XCTest only. Asks the test system's own accessibility interface whether VoiceOver stops at a thing (the Accessibility
// Inspector's "element"), and for its traits. The attribute names are XCTest's own.
#import <objc/runtime.h>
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
/// The double tap of VoiceOver on one thing: the element's own "activate", without a finger. "done", or what went wrong.
// this XCTest wants an object that knows its actionNumber: XCUIAccessibilityAction, made from the number of a press
+ (NSArray *)actions:(NSMutableString *)said {
    Class c = NSClassFromString(@"XCUIAccessibilityAction"); SEL s = NSSelectorFromString(@"initWithAXAction:");
    if (![c instancesRespondToSelector:s]) { [said appendString:@" no such action"]; return @[]; }
    id o = ((id (*)(id, SEL, int))objc_msgSend)([c alloc], s, 2010); return o ? @[o] : @[];
}
+ (NSString *)press:(id)snapshot {
    if (!iface) return @"no interface";
    @try {
        id element = [snapshot valueForKey:@"accessibilityElement"];
        if (!element) return @"no element";
        SEL s = NSSelectorFromString(@"performAction:onElement:value:error:");
        if (![iface respondsToSelector:s]) return @"no method";
        // the arguments' types are read first: an XCTest that takes other ones gets no call, and says which it takes
        NSMethodSignature *g = [iface methodSignatureForSelector:s]; if (!g) return @"no signature";
        NSMutableString *t = [NSMutableString stringWithFormat:@"%s:", g.methodReturnType];
        for (NSUInteger i = 2; i < g.numberOfArguments; i++) [t appendFormat:@" %s", [g getArgumentTypeAtIndex:i]];
        char k = [g getArgumentTypeAtIndex:2][0];
        // an XCTest that takes an object gets, one after the other, the number and the names an action can have
        NSMutableString *said = [NSMutableString string]; NSArray *tries = k == '@' ? [self actions:said] : @[@2010];
        for (id one in tries) { @try {
            NSInvocation *v = [NSInvocation invocationWithMethodSignature:g]; v.target = iface; v.selector = s;
            int small = 2010; long long big = 2010; __unsafe_unretained id boxed = one, el = element, none = nil; NSError *__autoreleasing err = nil; NSError *__autoreleasing *where = &err;
            if (k == 'i' || k == 'I') [v setArgument:&small atIndex:2]; else if (k == 'q' || k == 'Q') [v setArgument:&big atIndex:2]; else if (k == '@') [v setArgument:&boxed atIndex:2]; else return [@"unknown " stringByAppendingString:t];
            [v setArgument:&el atIndex:3]; [v setArgument:&none atIndex:4]; [v setArgument:&where atIndex:5];
            [v invoke]; BOOL ok = NO; if (g.methodReturnLength == sizeof(BOOL)) [v getReturnValue:&ok];
            if (ok) return [NSString stringWithFormat:@"done with %@ %@ %@", [one class], one, t];
            [said appendFormat:@" [%@ refused: %@]", one, err.localizedDescription ?: @""];
        } @catch (NSException *e) { [said appendFormat:@" [%@: %@]", one, [e.reason substringToIndex:MIN((NSUInteger)240, e.reason.length)]]; } }
        return [NSString stringWithFormat:@"NOTHING %@%@", t, said];
    } @catch (NSException *e) { return [NSString stringWithFormat:@"%@ %@", e.name, e.reason ?: @""]; }
}
@end
