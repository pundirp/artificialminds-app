// The hinge of the iPhone Duo simulator, for the store pictures of its inner screen. Runs inside the UI test, on the one
// simulator the job made. No supported command opens the Duo; this sends the event that the hinge slider in Device Hub
// sends. From Duet's and Astra's walks (UITests/Duet/AMDuetPose.m on duet/walk2); the protocol was documented by apptects:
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
@interface AMStorePose : NSObject
@end
@implementation AMStorePose
+ (void)pose:(NSNumber *)degrees {
    if (![NSProcessInfo.processInfo.environment[@"AM_HOST_DIR"] length]) return;
    void *io=dlopen("/System/Library/Frameworks/IOKit.framework/IOKit",RTLD_NOW);
    if(!io) return;
#define RESOLVE(ret,fn,params) ret (*fn) params = dlsym(io,#fn); if(!fn) return
    RESOLVE(void *,IOHIDEventSystemClientCreateWithType,(void *,int,void *));
    RESOLVE(void,IOHIDEventSystemClientSetDispatchQueue,(void *,dispatch_queue_t));
    RESOLVE(void,IOHIDEventSystemClientActivate,(void *));
    RESOLVE(void *,IOHIDVirtualServiceClientCreate,(void *,NSDictionary *,void *,void *,void *));
    RESOLVE(CFDataRef,IOCFSerialize,(NSDictionary *,CFOptionFlags));
    RESOLVE(CFTypeRef,IOHIDEventCreateVendorDefinedEvent,(void *,uint64_t,unsigned,unsigned,unsigned,const UInt8 *,CFIndex,unsigned));
    RESOLVE(bool,IOHIDVirtualServiceClientDispatchEvent,(void *,CFTypeRef));
    static dispatch_queue_t queue;
    queue=dispatch_queue_create("test.duo.pose",DISPATCH_QUEUE_SERIAL);
    void *client=IOHIDEventSystemClientCreateWithType(NULL,2,NULL);
    if(!client) return;
    IOHIDEventSystemClientSetDispatchQueue(client,queue);
    IOHIDEventSystemClientActivate(client);
    attrs=@{@"Product":@"Duo test pose",@"Transport":@"Virtual",
        @"PrimaryUsage":@91,@"PrimaryUsagePage":@0xff61,
        @"DeviceUsagePairs":@[@{@"DeviceUsage":@91,@"DeviceUsagePage":@0xff61}]};
    void *hinge=IOHIDVirtualServiceClientCreate(client,attrs,&handlers,NULL,NULL);
    if(!hinge) return;
    [NSThread sleepForTimeInterval:1];
    CFDataRef bytes=IOCFSerialize(@{@"type":@"range",@"value":@(degrees.doubleValue),@"source":@"hinge-slider-control"},0);
    if(!bytes) return;
    CFTypeRef event=IOHIDEventCreateVendorDefinedEvent(NULL,mach_absolute_time(),0xff61,91,0,CFDataGetBytePtr(bytes),CFDataGetLength(bytes),0);
    if(event) {
        IOHIDVirtualServiceClientDispatchEvent(hinge,event);
        CFRelease(event);
    }
    CFRelease(bytes);
    [NSThread sleepForTimeInterval:4];
}
@end
#endif
