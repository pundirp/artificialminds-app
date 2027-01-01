// XCTest only, and only in Duet's walk (DUET_DIR set). Any key of a hardware keyboard, with modifiers held, as ordinary UIKit events.
// Virtual service pattern as in UITests/Finger/AMTestKeyboard.m, documented by apptects UG and auto-mobile
// https://gist.github.com/apptects/085207d48d163ac9c353aefee1cb6752
#import <Foundation/Foundation.h>
#if TARGET_OS_SIMULATOR
#import <dlfcn.h>
#import <mach/mach_time.h>
static NSDictionary *attrs;
static void changed(void *a,void *b,void *c,unsigned kind,void *d){}
static bool setValue(void *a,void *b,void *c,void *k,void *v){return false;}
static void *valueFor(void *a,void *b,void *c,void *k){
    id result = attrs[(__bridge NSString *)k];
    return (__bridge_retained void *)result;
}
static void *sample(void *a,void *b,void *c,unsigned kind,void *d,unsigned opts){return NULL;}
static int outputEvent(void *a,void *b,void *c,void *d){return (int)0xe00002c7;}
static struct {
    typeof(changed) *notify;
    typeof(setValue) *set;
    typeof(valueFor) *copy;
    typeof(sample) *sampleFn;
    typeof(outputEvent) *send;
} handlers = {changed,setValue,valueFor,sample,outputEvent};
@interface AMDuetKeys : NSObject
@end
@implementation AMDuetKeys
/// The keys' HID numbers: all but the last are held while the last is pressed.
+ (void)press:(NSArray<NSNumber *> *)codes { [self press:codes gap:@0.05]; }
/// The same with its own time between two keys: a hand holds the first for a while before the second comes down.
+ (void)press:(NSArray<NSNumber *> *)codes gap:(NSNumber *)gap {
    if (![NSProcessInfo.processInfo.environment[@"DUET_DIR"] length] || !codes.count) return;
    void *io=dlopen("/System/Library/Frameworks/IOKit.framework/IOKit",RTLD_NOW);
    if(!io) return;
#define RESOLVE(ret,fn,params) ret (*fn) params = dlsym(io,#fn); if(!fn) return
    RESOLVE(void *,IOHIDEventSystemClientCreateWithType,(void *,int,void *));
    RESOLVE(void,IOHIDEventSystemClientSetDispatchQueue,(void *,dispatch_queue_t));
    RESOLVE(void,IOHIDEventSystemClientActivate,(void *));
    RESOLVE(void *,IOHIDVirtualServiceClientCreate,(void *,NSDictionary *,void *,void *,void *));
    RESOLVE(CFTypeRef,IOHIDEventCreateKeyboardEvent,(void *,uint64_t,unsigned,unsigned,bool,unsigned));
    RESOLVE(bool,IOHIDVirtualServiceClientDispatchEvent,(void *,CFTypeRef));
    static void *keyboard;
    static dispatch_queue_t queue;
    if (!keyboard) {
        queue=dispatch_queue_create("duet.keyboard",DISPATCH_QUEUE_SERIAL);
        void *client=IOHIDEventSystemClientCreateWithType(NULL,2,NULL);
        if(!client) return;
        IOHIDEventSystemClientSetDispatchQueue(client,queue);
        IOHIDEventSystemClientActivate(client);
        attrs=@{@"Product":@"Duet keyboard",@"Transport":@"Virtual",
            @"PrimaryUsage":@6,@"PrimaryUsagePage":@1,
            @"DeviceUsagePairs":@[@{@"DeviceUsage":@6,@"DeviceUsagePage":@1}]};
        keyboard=IOHIDVirtualServiceClientCreate(client,attrs,&handlers,NULL,NULL);
        if(!keyboard) return;
        [NSThread sleepForTimeInterval:1];
    }
    NSUInteger n=codes.count;
    for (NSUInteger i=0;i<2*n;i++) {
        bool down=i<n; unsigned usage=codes[down?i:2*n-1-i].unsignedIntValue;
        CFTypeRef event=IOHIDEventCreateKeyboardEvent(NULL,mach_absolute_time(),7,usage,down,0);
        if(!event) return;
        IOHIDVirtualServiceClientDispatchEvent(keyboard,event);
        CFRelease(event);
        [NSThread sleepForTimeInterval:down&&i+1<n?gap.doubleValue:0.05];
    }
}
@end
#endif
