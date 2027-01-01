// Put into every program that a simulator of this job starts (launchctl setenv DYLD_INSERT_LIBRARIES in that simulator alone), and idle in all
// but the app: there a start by the finger on the icon gets the switches that a start by the test has, so the app asks this machine's copy of the
// site and never the live one. It changes nothing else. DUET_ROOT is the job's folder, and each simulator has its own file args-<udid>.txt.
#import <Foundation/Foundation.h>
#import <crt_externs.h>
#import <dlfcn.h>
#import <objc/runtime.h>
static void note(NSString *dir, NSString *udid, NSString *line) {
    FILE *f = fopen([dir stringByAppendingFormat:@"/started-%@.txt", udid].UTF8String, "a"); if (f) { fprintf(f, "%s\n", line.UTF8String); fclose(f); } }
__attribute__((constructor)) static void begin(void) { @autoreleasepool {
    const char *u = getenv("SIMULATOR_UDID"); NSString *b = NSBundle.mainBundle.bundleIdentifier; if (!u || !b) return;
    BOOL ours = [b isEqualToString:@"org.artificial-minds.app"]; if (!ours && ![b isEqualToString:@"com.apple.Preferences"]) return;
    NSString *dir = @DUET_ROOT, *sim = @(u); int n = *_NSGetArgc(); char **old = *_NSGetArgv();
    for (int i = 1; i < n; i++) if (!strcmp(old[i], "-uiTestingSiteAt")) { note(dir, sim, [b stringByAppendingString:@" with its own switches"]); return; }
    if (!ours) { note(dir, sim, [b stringByAppendingString:@" reached"]); return; }
    NSArray *rows = [[NSString stringWithContentsOfFile:[dir stringByAppendingFormat:@"/args-%@.txt", sim] encoding:NSUTF8StringEncoding error:nil] componentsSeparatedByString:@"\n"];
    NSArray *words = [rows.firstObject componentsSeparatedByString:@" "];
    if (words.count < 2) { note(dir, sim, @"no switches: ended"); _exit(3); }
    char **now = calloc(words.count + 2, sizeof(char *)); now[0] = old[0]; int k = 1;
    for (NSString *w in words) if (w.length) now[k++] = strdup(w.UTF8String);
    *_NSGetArgc() = k; *_NSGetArgv() = now;
    static NSArray *mine; mine = @[@(old[0])]; for (NSString *w in words) if (w.length) mine = [mine arrayByAddingObject:w];
    for (Class c = object_getClass(NSProcessInfo.processInfo); c && c != NSObject.class; c = class_getSuperclass(c)) {   // it may have read its words already
        unsigned n = 0; Method *all = class_copyMethodList(c, &n);
        for (unsigned i = 0; i < n; i++) if (method_getName(all[i]) == @selector(arguments)) method_setImplementation(all[i], imp_implementationWithBlock(^NSArray *(id me) { return mine; }));
        free(all);
    }
    if (NSProcessInfo.processInfo.arguments.count < 3) { note(dir, sim, @"SWITCHES NOT IN: ended"); _exit(3); }   // it never goes on without them: it would ask the live site
    note(dir, sim, [NSString stringWithFormat:@"%@ by the icon, %@", b, NSProcessInfo.processInfo.arguments.count > 2 ? @"switches in" : @"SWITCHES NOT IN"]);
    if (rows.count > 1 && [rows[1] length]) { setenv("DUET_PROBE", [rows[1] UTF8String], 1); dlopen([dir stringByAppendingString:@"/probe.dylib"].UTF8String, RTLD_NOW); }
} }
