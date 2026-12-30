// Scratch, never merge. No line of the app: threads that send messages to strings, while other classes' method caches come and go.
//   stress SECONDS CHILDREN     each child runs so long, and the parent counts how they ended
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <pthread.h>
#import <spawn.h>
#import <sys/wait.h>
#import <stdatomic.h>
#include <stdlib.h>
#include <signal.h>
#include <mach-o/dyld.h>
extern char **environ;
static double seconds; static _Atomic uint64_t sent, made;
static uint64_t imp0(id s, SEL c) { return 7; }
static void *reader(void *a) {
  CFStringRef cf = CFStringCreateWithCString(NULL, "https://artificial-minds.org/img/home/01-stillpoint-knot-700.webp", kCFStringEncodingASCII);
  NSString *s = (__bridge NSString *)cf; SEL fast = NSSelectorFromString(@"_fastCStringContents:"); uint64_t n = 0, x = 0;
  const char *(*send)(id, SEL, BOOL) = (void *)objc_msgSend;
  for (;;) { for (int i = 0; i < 1000; i++) { x += [s length]; x += (uint64_t)send(s, fast, NO); [s hash]; CFRetain(cf); CFRelease(cf); } n += 5000; atomic_fetch_add(&sent, 5000); if (x == 1) puts("x"); }
}
static void *churn(void *a) {     // new classes, whose caches grow from 2 to 256 places: each old one is thrown away
  char name[64]; long me = (long)a; SEL common[] = {@selector(length), NSSelectorFromString(@"_fastCStringContents:"), @selector(hash), @selector(retain), @selector(release)};
  SEL sels[200]; for (int i = 0; i < 200; i++) { snprintf(name, 64, "am_method_%d", i); sels[i] = sel_registerName(name); }
  uint64_t (*send)(id, SEL) = (void *)objc_msgSend;
  for (long k = 0;; k++) {
    snprintf(name, 64, "AMChurn_%ld_%ld", me, k); Class c = objc_allocateClassPair([NSObject class], name, 0);
    for (int i = 0; i < 200; i++) class_addMethod(c, sels[i], (IMP)imp0, "Q@:"); for (int i = 0; i < 3; i++) class_addMethod(c, common[i], (IMP)imp0, "Q@:");
    objc_registerClassPair(c); id o = class_createInstance(c, 0);
    for (int i = 0; i < 200; i++) { send(o, sels[i]); if (i % 20 == 0) for (int j = 0; j < 3; j++) send(o, common[j]); }
    object_dispose(o); objc_disposeClassPair(c); atomic_fetch_add(&made, 1);
  }
}
static void *flush(void *a) {     // the string class gets a new method now and then, as when a framework is loaded: its cache is emptied and made again
  char name[64]; Class c = NSClassFromString(@"__NSCFString");
  for (long k = 0;; k++) { snprintf(name, 64, "am_added_%ld", k); class_addMethod(c, sel_registerName(name), (IMP)imp0, "Q@:"); usleep(200); }
}
int main(int argc, char **argv) {
  seconds = atof(argv[1]); int children = argc > 2 ? atoi(argv[2]) : 0;
  if (children) {
    char me[4096]; uint32_t size = sizeof me; _NSGetExecutablePath(me, &size); int ended[64] = {0}, fine = 0;
    for (int i = 0; i < children; i++) { pid_t p; char *args[] = {me, argv[1], NULL}; if (posix_spawn(&p, me, NULL, NULL, args, environ)) { puts("STRESS cannot start a child"); return 1; }
      int st; waitpid(p, &st, 0); if (WIFSIGNALED(st)) ended[WTERMSIG(st) & 63]++; else fine++; }
    printf("STRESS %d children of %.0f s: %d ended well", children, seconds, fine); for (int i = 0; i < 64; i++) if (ended[i]) printf(", %d by signal %d", ended[i], i); printf("\n"); return 0; }
  pthread_t t; for (long i = 0; i < 4; i++) pthread_create(&t, NULL, reader, (void *)i); for (long i = 0; i < 2; i++) pthread_create(&t, NULL, churn, (void *)i); pthread_create(&t, NULL, flush, NULL);
  usleep((useconds_t)(seconds * 1e6)); printf("STRESS child: %llu messages, %llu classes\n", (unsigned long long)sent, (unsigned long long)made); fflush(stdout); _exit(0);
}
