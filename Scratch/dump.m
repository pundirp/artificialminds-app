// Scratch, never merge. Prints the machine code of a few system functions of the simulator's iOS, by image and offset.
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import <mach-o/dyld.h>
#import <dlfcn.h>
#include <string.h>
static const char *img; static const uint8_t *base(const char *n) {
  for (uint32_t i = 0; i < _dyld_image_count(); i++) { const char *p = _dyld_get_image_name(i); const char *q = strrchr(p, '/'); if (q && !strcmp(q + 1, n)) return (const uint8_t *)_dyld_get_image_header(i); }
  return NULL;
}
static void name(uint64_t a) {
  Dl_info d; const char *im = "?";
  if (dladdr((void *)a, &d)) { im = strrchr(d.dli_fname, '/'); printf(" -> %s %s+%llu", im ? im + 1 : "?", d.dli_sname ?: "?", a - (uint64_t)d.dli_saddr); }
  const uint32_t *w = (const uint32_t *)a;
  // a selector stub: adrp x1; (ldr|add) x1; b/br
  for (int k = 0; k < 2; k++) if ((w[k] & 0x9f00001f) == 0x90000001) {
    int64_t imm = (((int64_t)(w[k] >> 5) & 0x7ffff) << 2 | ((w[k] >> 29) & 3)); if (imm & (1 << 20)) imm -= (1 << 21);
    uint64_t page = ((a + 4 * k) & ~0xfffULL) + (imm << 12); uint32_t n = w[k + 1];
    if ((n & 0xffc003ff) == 0xf9400021) printf(" SEL %s", *(const char **)(page + ((n >> 10) & 0xfff) * 8));
    else if ((n & 0xffc003ff) == 0x91000021) printf(" SEL %s", (const char *)(page + ((n >> 10) & 0xfff)));
    break;
  }
}
static void code(const char *im, uint64_t from, uint64_t to, const char *what) {
  const uint8_t *b = base(im); printf("CODE %s %s\n", im, what); if (!b) { printf("CODE not loaded\n"); return; }
  for (uint64_t o = from; o < to; o += 4) {
    uint32_t w = *(const uint32_t *)(b + o); printf("W %llx %08x", o, w);
    if ((w & 0x7c000000) == 0x14000000) { int64_t d = w & 0x3ffffff; if (d & 0x2000000) d -= 0x4000000; name((uint64_t)(b + o) + d * 4); }
    printf("\n");
  }
}
int main(void) { @autoreleasepool {
  for (NSString *p in @[@"/System/Library/PrivateFrameworks/AXCoreUtilities.framework/AXCoreUtilities"]) {
    NSString *r = NSProcessInfo.processInfo.environment[@"SIMULATOR_ROOT"] ?: @""; void *h = dlopen([r stringByAppendingString:p].UTF8String, RTLD_NOW); if (!h) h = dlopen(p.UTF8String, RTLD_NOW); printf("CODE loaded %d\n", h != NULL); }
  printf("BASE CoreFoundation %p Foundation %p\n", base("CoreFoundation"), base("Foundation"));
  code("CoreFoundation", 0x6ba50 - 8, 0x6ba50 + 100, "OUTLINED_FUNCTION_0");
  code("CoreFoundation", 0x11d3c - 220, 0x11d3c + 80, "the caller in crash A");
  code("Foundation", 0x9f2cb8 - 60, 0x9f2cb8 + 20, "where crash A landed");
  code("Foundation", 0x106584c, 0x106584c + 16, "stub");
  { const uint32_t *w = (const uint32_t *)(base("Foundation") + 0x106584c); // adrp x16; ldr x16 (or add); br
    for (int k = 0; k < 3; k++) if ((w[k] & 0x9f000000) == 0x90000000) { int64_t imm = (((int64_t)(w[k] >> 5) & 0x7ffff) << 2 | ((w[k] >> 29) & 3)); if (imm & (1 << 20)) imm -= (1 << 21);
      uint64_t page = ((uint64_t)(w + k) & ~0xfffULL) + (imm << 12); uint32_t n = w[k + 1]; uint64_t t = (n & 0xffc00000) == 0xf9400000 ? *(uint64_t *)(page + ((n >> 10) & 0xfff) * 8) : page + ((n >> 10) & 0xfff);
      printf("STUB leads to"); name(t); printf("\n");
      for (int i = 0; i < 60; i++) { uint32_t x = ((uint32_t *)t)[i]; printf("W %x %08x", i * 4, x); if ((x & 0x7c000000) == 0x14000000) { int64_t d = x & 0x3ffffff; if (d & 0x2000000) d -= 0x4000000; name(t + i * 4 + d * 4); } printf("\n"); } } }
  { extern void objc_msgSend(void); const uint32_t *w = (const uint32_t *)&objc_msgSend; printf("CODE objc_msgSend\n"); for (int i = 0; i < 80; i++) printf("W %x %08x\n", i * 4, w[i]); }
  Class c = NSClassFromString(@"__NSCFString");
  for (NSString *s in @[@"getCharacters:range:", @"_fastCStringContents:", @"_fastCharacterContents", @"lastPathComponent", @"length", @"containsString:", @"retain", @"release", @"_getCString:maxLength:encoding:", @"characterAtIndex:", @"hash", @"isEqualToString:", @"stringWithUTF8String:", @"rangeOfString:", @"copy", @"hasSuffix:", @"hasPrefix:", @"isNSString__", @"_isDeallocating", @"_tryRetain", @"allowsWeakReference", @"_cfTypeID", @"UTF8String", @"autorelease"]) {
    printf("IMP %s sel %p imp %p", s.UTF8String, (void *)NSSelectorFromString(s), (void *)class_getMethodImplementation(c, NSSelectorFromString(s))); name((uint64_t)class_getMethodImplementation(c, NSSelectorFromString(s))); printf("\n"); }
  printf("CLASS __NSCFString %p\n", (__bridge void *)c); printf("SEL A 0x237ad455a = %.60s\n", (const char *)0x237ad455a); SEL q = (SEL)0x237ad455a; if (strlen(sel_getName(q)) < 60) { printf("IMP A %p", (void *)class_getMethodImplementation(c, sel_registerName(sel_getName(q)))); name((uint64_t)class_getMethodImplementation(c, sel_registerName(sel_getName(q)))); printf("\n"); }
} return 0; }
