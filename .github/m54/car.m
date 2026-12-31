// Scratch: writes every flat picture of the icon in a compiled catalog, with its alpha, to see what the App Store gets.
#import <objc/runtime.h>
#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>
#import <ImageIO/ImageIO.h>
@interface CUICatalog : NSObject
- (id)initWithURL:(NSURL *)u error:(NSError **)e;
- (void)enumerateNamedLookupsUsingBlock:(void (^)(id))b;
@end
int main(int c, char **v) { @autoreleasepool {
  CUICatalog *k = [[CUICatalog alloc] initWithURL:[NSURL fileURLWithPath:@(v[1])] error:nil];
  __block int n = 0;
  [k enumerateNamedLookupsUsingBlock:^(id x) { @try {
    CGImageRef i = NULL;
    if ([x respondsToSelector:@selector(image)]) i = (__bridge CGImageRef)[x performSelector:@selector(image)];
    if (!i) { printf("M54 car: %s, no flat picture\n", object_getClassName(x)); return; }
    if (CFGetTypeID(i) != CGImageGetTypeID()) { printf("M54 car: %s other\n", object_getClassName(x)); return; }
    n++;
    printf("M54 car %d: %s %zu x %zu alpha %d\n", n, object_getClassName(x), CGImageGetWidth(i), CGImageGetHeight(i), (int)CGImageGetAlphaInfo(i));
    NSString *p = [NSString stringWithFormat:@"%s/car-%02d-%zu.png", v[2], n, CGImageGetWidth(i)];
    CGImageDestinationRef d = CGImageDestinationCreateWithURL((__bridge CFURLRef)[NSURL fileURLWithPath:p], CFSTR("public.png"), 1, NULL);
    CGImageDestinationAddImage(d, i, NULL); CGImageDestinationFinalize(d);
  } @catch (NSException *e) { printf("M54 car: an exception\n"); } }];
  return 0; } }
