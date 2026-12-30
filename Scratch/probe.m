// Scratch, never merge. No line of the app. A thread is stopped inside objc_msgSend just after it has read where its class's method cache is.
// Then that cache is thrown away and much other garbage is made. The runtime must not free the cache as long as the thread stands there.
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <mach/mach.h>
#import <malloc/malloc.h>
#import <pthread.h>
#import <dlfcn.h>
#import <mach-o/dyld.h>
#import <mach-o/loader.h>
#include <string.h>
#include <stdlib.h>
static uint64_t imp0(id s, SEL c) { return 7; }
static _Atomic long wrongly;
static uint64_t wrong(id s, SEL c) { wrongly++; return 9; }      // nobody ever sends a message to this function
static id thing; static SEL ask;
static void *reader(void *a) { uint64_t (*send)(id, SEL) = (void *)objc_msgSend; uint64_t x = 0; for (;;) x += send(thing, ask); return (void *)x; }
static uint64_t (*sendQ)(id, SEL) = (void *)objc_msgSend;
static void churn(int classes) {
  static long k; static SEL sels[200]; char name[64];
  if (!sels[0]) for (int i = 0; i < 200; i++) { snprintf(name, 64, "am_method_%d", i); sels[i] = sel_registerName(name); }
  for (int n = 0; n < classes; n++) { snprintf(name, 64, "AMChurn_%ld", k++); Class c = objc_allocateClassPair([NSObject class], name, 0);
    for (int i = 0; i < 200; i++) class_addMethod(c, sels[i], (IMP)imp0, "Q@:"); objc_registerClassPair(c); id o = class_createInstance(c, 0);
    for (int i = 0; i < 200; i++) sendQ(o, sels[i]); object_dispose(o); }
}
static void users(void) {          // who in libobjc reads the runtime's table of places where a cache is read
  uint64_t table = (uint64_t)dlsym(RTLD_DEFAULT, "objc_restartableRanges"); if (!table) { printf("USE no table\n"); return; }
  for (uint32_t i = 0; i < _dyld_image_count(); i++) { const char *q = strrchr(_dyld_get_image_name(i), '/'); if (!q || strcmp(q, "/libobjc.A.dylib")) continue;
    const uint32_t *b = (const uint32_t *)_dyld_get_image_header(i); int found = 0;
    for (long o = 0x400; o < 0x3a000 / 4 && found < 4; o++) { uint32_t w = b[o]; if ((w & 0x9f000000) != 0x90000000) continue;
      int64_t imm = (((int64_t)(w >> 5) & 0x7ffff) << 2 | ((w >> 29) & 3)); if (imm & (1 << 20)) imm -= (1 << 21);
      uint64_t page = ((uint64_t)(b + o) & ~0xfffULL) + (imm << 12); int rd = w & 31;
      for (int k = 1; k < 6; k++) { uint32_t n = b[o + k]; if (((n >> 5) & 31) != rd) continue; uint64_t at = 0;
        if ((n & 0xffc00000) == 0x91000000) at = page + ((n >> 10) & 0xfff);
        else if ((n & 0xffc00000) == 0xf9400000) { uint64_t slot = page + ((n >> 10) & 0xfff) * 8; vm_size_t got = 0; uint64_t v = 0; if (vm_read_overwrite(mach_task_self(), slot, 8, (vm_address_t)&v, &got) == KERN_SUCCESS) at = v; }
        if (at < table - 32 || at > table + 32) continue;
        printf("USE of table%+lld at libobjc %lx\n", (long long)(at - table), o * 4); found++;
        for (long j = o - 60; j < o + 70; j++) printf("W %lx %08x\n", j * 4, b[j]);
        o += 70; break; } } }
}
int main(int argc, char **argv) { @autoreleasepool {
  setvbuf(stdout, NULL, _IOLBF, 0);
  ask = sel_registerName("am_ask"); Class c = objc_allocateClassPair([NSObject class], "AMProbe", 0); class_addMethod(c, ask, (IMP)imp0, "Q@:"); objc_registerClassPair(c); thing = class_createInstance(c, 0);
  pthread_t t; pthread_create(&t, NULL, reader, NULL); usleep(20000); mach_port_t r = pthread_mach_thread_np(t);
  uint64_t f = (uint64_t)&objc_msgSend; int stood = 0, kept = 0, again = 0, used = 0; char name[64];
  for (int n = 0; n < 400000 && stood < 200; n++) {
    thread_suspend(r); arm_thread_state64_t s; mach_msg_type_number_t count = ARM_THREAD_STATE64_COUNT;
    thread_get_state(r, ARM_THREAD_STATE64, (thread_state_t)&s, &count); uint64_t pc = arm_thread_state64_get_pc(s);
    uint64_t now = ((uint64_t *)c)[2] & 0xffffffffffffULL; void *cache = (void *)now; size_t size = malloc_size(cache); void *mine[4000]; int m = 0;
    if (pc > f && pc < f + 0x40 && s.__x[10] == now && size >= 32) {       // it has read where the cache is, and not yet what is in it
      snprintf(name, 64, "am_new_%d", n); class_addMethod(c, sel_registerName(name), (IMP)imp0, "Q@:"); churn(12); stood++;
      if (malloc_size(cache) > 0) kept++;
      else { while (m < 4000 && (m == 0 || mine[m - 1] != cache)) mine[m++] = malloc(size);
        if (mine[m - 1] == cache) { again++; uint64_t *w = cache; for (size_t i = 0; i + 1 < size / 8; i += 2) { w[i] = (uint64_t)(void *)wrong ^ (uint64_t)c; w[i + 1] = (uint64_t)ask; } } }
      long before = wrongly; thread_resume(r); usleep(3000); used += wrongly > before;
      if (stood <= 3) printf("PROBE stopped at objc_msgSend+%llx: its cache is %s\n", pc - f, wrongly > before ? "freed, and the thread then called a function out of what somebody else wrote there" : m ? "freed" : "still there");
      for (int i = 0; i < m; i++) free(mine[i]);
    } else thread_resume(r);
    for (volatile int i = 0; i < (n * 37) % 400; i++) {}
  }
  printf("PROBE %d stops with the cache's address in hand: not freed or in other hands %d, freed and written by this probe %d, the wrong function called %d\n", stood, kept, again, used);
} return 0; }
