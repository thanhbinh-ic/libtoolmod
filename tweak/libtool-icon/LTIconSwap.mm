// LTIconSwap.mm — dylib đi kèm: đổi icon nút nổi (LTGalaxyButton) của libtool.dylib lúc chạy.
// Không sửa libtool.dylib. Hook -[LTGalaxyButton initWithFrame:logo:] và thay UIImage bằng icon của bạn.
// Nguồn icon (ưu tiên từ trên xuống):
//   1. icon.png đặt cạnh file này lúc build (được nhúng sẵn vào dylib qua icon_data.h)
//   2. LTIcon.png trong thư mục Documents của app
//   3. LTIcon.png trong bundle app (.app/LTIcon.png)
#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <mach-o/dyld.h>

#if __has_include("icon_data.h")
#include "icon_data.h"          // do build.sh sinh ra: icon_png[], icon_png_len
#define HAVE_EMBED 1
#endif

typedef id (*InitIMP)(id, SEL, CGRect, id);
static InitIMP gOrig = NULL;
static UIImage* gIcon = nil;
static BOOL gTried = NO;

static UIImage* LoadIcon(void) {
    if (gTried) return gIcon;
    gTried = YES;
    NSData* d = nil;
#ifdef HAVE_EMBED
    d = [NSData dataWithBytes:icon_png length:icon_png_len];
#endif
    if (!d.length) {
        NSString* docs = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
        for (NSString* p in @[[docs stringByAppendingPathComponent:@"LTIcon.png"],
                              [NSBundle.mainBundle.bundlePath stringByAppendingPathComponent:@"LTIcon.png"]]) {
            d = [NSData dataWithContentsOfFile:p];
            if (d.length) break;
        }
    }
    if (d.length) gIcon = [UIImage imageWithData:d scale:UIScreen.mainScreen.scale];
    NSLog(@"[LTIconSwap] icon %@", gIcon ? @"da nap" : @"KHONG tim thay -> giu icon goc");
    return gIcon;
}

static BOOL Install(void) {
    if (gOrig) return YES;
    Class c = objc_getClass("LTGalaxyButton");
    if (!c) return NO;
    Method m = class_getInstanceMethod(c, sel_registerName("initWithFrame:logo:"));
    if (!m) return NO;
    gOrig = (InitIMP)method_getImplementation(m);
    method_setImplementation(m, imp_implementationWithBlock(^id(id s, CGRect f, id logo) {
        UIImage* mine = LoadIcon();
        id r = gOrig(s, sel_registerName("initWithFrame:logo:"), f, mine ? (id)mine : logo);
        if (mine && r) {
            SEL lg = sel_registerName("logo");
            if ([r respondsToSelector:lg]) {
                id iv = ((id (*)(id, SEL))objc_msgSend)(r, lg);
                if ([iv isKindOfClass:UIImageView.class]) ((UIImageView*)iv).image = mine;
            }
        }
        return r;
    }));
    NSLog(@"[LTIconSwap] da hook LTGalaxyButton");
    return YES;
}

static void OnImage(const struct mach_header* mh, intptr_t slide) { Install(); }

__attribute__((constructor)) static void LTIconInit(void) {
    if (!Install()) _dyld_register_func_for_add_image(OnImage);   // libtool nạp sau -> hook khi nó xuất hiện
}
