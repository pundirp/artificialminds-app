// XCTest only. Virtual service pattern documented by apptects UG and auto-mobile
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
// Test-only keyboard on this isolated simulator. The app receives ordinary UIKit events.
@interface AMTestKeyboard : NSObject
@end
@implementation AMTestKeyboard
+ (void)press:(NSNumber *)code {
    if (![NSProcessInfo.processInfo.environment[@"SIMULATOR_DEVICE_NAME"] hasPrefix:@"am-ci-"]) return;
    unsigned usage = code.unsignedIntValue;
    if (usage != 79 && usage != 80 && usage != 41) return;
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
        queue=dispatch_queue_create("test.duo.keyboard",DISPATCH_QUEUE_SERIAL);
        void *client=IOHIDEventSystemClientCreateWithType(NULL,2,NULL);
        if(!client) return;
        IOHIDEventSystemClientSetDispatchQueue(client,queue);
        IOHIDEventSystemClientActivate(client);
        attrs=@{@"Product":@"Duo test keyboard",@"Transport":@"Virtual",
            @"PrimaryUsage":@6,@"PrimaryUsagePage":@1,
            @"DeviceUsagePairs":@[@{@"DeviceUsage":@6,@"DeviceUsagePage":@1}]};
        keyboard=IOHIDVirtualServiceClientCreate(client,attrs,&handlers,NULL,NULL);
        if(!keyboard) return;
        [NSThread sleepForTimeInterval:1];
    }
    for (int i=0;i<2;i++) {
        CFTypeRef event=IOHIDEventCreateKeyboardEvent(NULL,mach_absolute_time(),7,usage,i==0,0);
        if(!event) return;
        IOHIDVirtualServiceClientDispatchEvent(keyboard,event);
        CFRelease(event);
        [NSThread sleepForTimeInterval:0.07];
    }
}
@end
#endif
