// Scratch, never merge. Which class's method cache holds the values that the two crashes read?
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import <mach-o/dyld.h>
#import <dlfcn.h>
#include <string.h>
typedef struct { uint64_t location; unsigned short length, recovery; unsigned flags; } range_t;
static void where(uint64_t a) { Dl_info d; if (dladdr((void *)a, &d)) { const char *q = strrchr(d.dli_fname, '/'); printf("%s %s+%llu", q ? q + 1 : "?", d.dli_sname ?: "?", a - (uint64_t)d.dli_saddr); } else printf("?"); }
int main(void) { @autoreleasepool {
  NSString *root = NSProcessInfo.processInfo.environment[@"SIMULATOR_ROOT"] ?: @"";
  for (NSString *p in @[@"Frameworks/UIKit.framework/UIKit", @"Frameworks/SwiftUI.framework/SwiftUI", @"Frameworks/WebKit.framework/WebKit", @"Frameworks/WidgetKit.framework/WidgetKit", @"Frameworks/CoreSpotlight.framework/CoreSpotlight",
      @"Frameworks/Network.framework/Network", @"Frameworks/ImageIO.framework/ImageIO", @"Frameworks/Photos.framework/Photos", @"Frameworks/MessageUI.framework/MessageUI", @"PrivateFrameworks/AXCoreUtilities.framework/AXCoreUtilities", @"PrivateFrameworks/UIAccessibility.framework/UIAccessibility", @"PrivateFrameworks/AccessibilityUtilities.framework/AccessibilityUtilities"]) {
    NSString *f = [@"/System/Library/" stringByAppendingString:p];
    if (!dlopen([root stringByAppendingString:f].UTF8String, RTLD_NOW) && !dlopen(f.UTF8String, RTLD_NOW)) printf("MATCH not loaded %s\n", f.lastPathComponent.UTF8String); }
  Class X = NSClassFromString(@"__NSCFString"); uint64_t x = (uint64_t)X;
  SEL retain = NSSelectorFromString(@"retain"), fast = NSSelectorFromString(@"_fastCStringContents:");
  uint64_t raw = 0x1c0eabcb8ULL ^ x, goodA = (uint64_t)class_getMethodImplementation(X, retain), goodB = (uint64_t)class_getMethodImplementation(X, fast);
  printf("MATCH class %llx raw of crash A %llx, a sound one would be %llx\n", x, raw, goodA ^ x);
  unsigned n = 0, tried = 0; Class *all = objc_copyClassList(&n); printf("MATCH %u classes\n", n);
  for (unsigned i = 0; i < n * 2; i++) {
    Class c = i < n ? all[i] : object_getClass(all[i - n]); uint64_t y = (uint64_t)c; tried++;
    uint64_t r = (uint64_t)class_getMethodImplementation(c, retain);
    if ((r ^ y) == raw) { printf("MATCH A: retain of %s%s, class %llx: ", i < n ? "" : "meta ", class_getName(c), y); where(r); printf("\n"); }
    // any other method of that class under any selector cannot be: the selector was compared. But say who is near.
    if (class_respondsToSelector(c, fast)) { uint64_t f = (uint64_t)class_getMethodImplementation(c, fast), land = f ^ y ^ x;
      if (land >= 0x1c01b1a00 && land < 0x1c01b1b48) { printf("MATCH B: %s%s class %llx would land at %llx = ", i < n ? "" : "meta ", class_getName(c), y, land); where(land); printf("\n"); } }
  }
  free(all); printf("MATCH tried %u, sound B %llx\n", tried, goodB);
  extern void objc_msgSend(void); extern void objc_msgLookup(void);
  printf("RANGE objc_msgSend at "); where((uint64_t)&objc_msgSend); printf(" %p\n", (void *)&objc_msgSend);
  for (uint32_t i = 0; i < _dyld_image_count(); i++) { const char *q = strrchr(_dyld_get_image_name(i), '/'); if (q && !strncmp(q, "/libobjc", 8)) printf("RANGE image %s %p\n", q + 1, (void *)_dyld_get_image_header(i)); }
  range_t *t = dlsym(RTLD_DEFAULT, "objc_restartableRanges"); printf("RANGE table %s\n", t ? "found" : "not exported");
  if (t) { printf("RANGE table at %p in ", (void *)t); where((uint64_t)t); printf("\n"); for (int i = 0; i < 48; i++) printf("RAW %d %016llx\n", i, ((uint64_t *)t)[i]); }
  for (int i = 0; 0 && t && t[i].location && i < 40; i++) { printf("RANGE %llx length %u ", t[i].location, t[i].length); where(t[i].location); printf("\n"); }
} return 0; }
