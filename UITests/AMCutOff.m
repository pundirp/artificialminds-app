// No screen test starts the app where it can ask the live site. The tests in Behaviours/ start it by FingerCase.launch,
// which sees to that. The older ones start it themselves, and 19 of their classes did so with no switch. This stands in
// front of the three ways to start an app and adds the switch that is missing: a made-up site on this machine when the full
// run has one (AM_OLD_SITE_PORT, Tests/full/servers.py), else no network at all. It can only take the network away.
#import <Foundation/Foundation.h>
#import <objc/message.h>
#import <objc/runtime.h>

static BOOL cutOff(NSArray<NSString *> *args) {
    if ([args containsObject:@"-uiTestingOffline"] || [args containsObject:@"-uiTestingSiteDown"]) return YES;
    NSUInteger at = [args indexOfObject:@"-uiTestingSiteAt"];
    if (at == NSNotFound || at + 1 >= args.count) return NO;
    NSInteger port = args[at + 1].integerValue;
    return port > 0 && port < 65536;
}

static void hold(id app) {
    // Another app, such as the browser, is started as it is: the app under test alone knows these switches.
    @try {
        NSString *name = [app valueForKey:@"bundleID"];
        if (name.length && ![name isEqualToString:@"org.artificial-minds.app"]) return;
    } @catch (NSException *e) {}
    NSArray<NSString *> *args = [app valueForKey:@"launchArguments"] ?: @[];
    if (cutOff(args)) return;
    NSString *port = NSProcessInfo.processInfo.environment[@"AM_OLD_SITE_PORT"];
    NSArray<NSString *> *more = port.integerValue > 0 ? @[@"-uiTestingSiteAt", port] : @[@"-uiTestingOffline"];
    [app setValue:[args arrayByAddingObjectsFromArray:more] forKey:@"launchArguments"];
    printf("CUTOFF the test gave no switch, so the app gets %s\n", more.firstObject.UTF8String);
}

@interface AMCutOff : NSObject
@end
@implementation AMCutOff
+ (void)load {
    Class c = NSClassFromString(@"XCUIApplication");
    for (NSString *name in @[@"launch", @"activate"]) {
        SEL s = NSSelectorFromString(name);
        Method m = class_getInstanceMethod(c, s);
        if (!m) { printf("CUTOFF this Xcode has no %s\n", name.UTF8String); continue; }
        void (*was)(id, SEL) = (void (*)(id, SEL))method_getImplementation(m);
        method_setImplementation(m, imp_implementationWithBlock(^(id app) { hold(app); was(app, s); }));
    }
    SEL s = NSSelectorFromString(@"openURL:");
    Method m = class_getInstanceMethod(c, s);
    if (!m) { printf("CUTOFF this Xcode has no openURL:\n"); return; }
    void (*was)(id, SEL, id) = (void (*)(id, SEL, id))method_getImplementation(m);
    method_setImplementation(m, imp_implementationWithBlock(^(id app, id url) { hold(app); was(app, s, url); }));
}
@end
