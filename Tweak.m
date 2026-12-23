#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>

// ==========================================
// ตั้งค่าโลโก้ สี และชื่อไฟล์ฉากหลังตรงนี้
// ==========================================
static NSString *const kTargetLogoText = @"luziano browser";         // ข้อความเดิมที่ต้องการเปลี่ยน
static NSString *const kNewLogoText    = @"luzia";      // ข้อความโลโก้ใหม่
static NSString *const kBgImageName    = @"custom_bg.png"; // ชื่อไฟล์รูปฉากหลัง (วางใน UGBrowser.app)

// สีธีมใหม่ (ตัวอย่าง: สีฟ้าสว่าง)
static UIColor *newAccentColor(void) {
    return [UIColor colorWithRed:0.20 green:0.75 blue:1.0 alpha:1.0];
}

// ฟังก์ชันช่วยสลับ Method (Swizzle)
static void swizzleMethod(Class cls, SEL origSel, SEL newSel) {
    Method origMethod = class_getInstanceMethod(cls, origSel);
    Method newMethod  = class_getInstanceMethod(cls, newSel);
    if (!origMethod || !newMethod) return;
    
    if (class_addMethod(cls, origSel, method_getImplementation(newMethod), method_getTypeEncoding(newMethod))) {
        class_replaceMethod(cls, newSel, method_getImplementation(origMethod), method_getTypeEncoding(origMethod));
    } else {
        method_exchangeImplementations(origMethod, newMethod);
    }
}

// 1. ดักเปลี่ยนข้อความและสีของโลโก้ "UG" (กรณีเป็น UILabel)
@implementation UILabel (UGCustomLogo)
- (void)ug_setText:(NSString *)text {
    if ([text isEqualToString:kTargetLogoText]) {
        [self ug_setText:kNewLogoText];
        self.textColor = newAccentColor();
        return;
    }
    [self ug_setText:text];
}
@end

// 2. ดักเปลี่ยนแสงฟุ้งสีแดงเป็นสีใหม่ (กรณีใช้ CAGradientLayer)
@implementation CAGradientLayer (UGCustomGlow)
- (void)ug_setColors:(NSArray *)colors {
    if (colors.count > 0) {
        NSMutableArray *updated = [NSMutableArray arrayWithCapacity:colors.count];
        UIColor *accent = newAccentColor();
        CGFloat nr, ng, nb, na;
        [accent getRed:&nr green:&ng blue:&nb alpha:&na];
        
        for (id obj in colors) {
            CGColorRef cgColor = (__bridge CGColorRef)obj;
            UIColor *uiColor = [UIColor colorWithCGColor:cgColor];
            CGFloat r = 0, g = 0, b = 0, a = 1;
            if ([uiColor getRed:&r green:&g blue:&b alpha:&a]) {
                // ตรวจจับโทนสีแดงเข้ม-แดงสด แล้วแทนที่ด้วยสีใหม่โดยคงความโปร่งแสงเดิมไว้
                if (r > 0.45 && g < 0.25 && b < 0.25 && a > 0.01) {
                    UIColor *replaced = [UIColor colorWithRed:nr green:ng blue:nb alpha:a];
                    [updated addObject:(__bridge id)replaced.CGColor];
                    continue;
                }
            }
            [updated addObject:obj];
        }
        [self ug_setColors:updated];
        return;
    }
    [self ug_setColors:colors];
}
@end

// 3. แทรกรูปฉากหลังเข้าไปที่หน้าหลัก (ถ้าใส่ไฟล์ custom_bg.png ไว้ในแอพ)
@implementation UIViewController (UGCustomBackground)
- (void)ug_viewDidLayoutSubviews {
    [self ug_viewDidLayoutSubviews];
    
    // ข้ามหน้าต่างระบบและหน้า Pop-up
    NSString *clsName = NSStringFromClass([self class]);
    if ([clsName hasPrefix:@"UI"] || [clsName hasPrefix:@"_UI"] || [clsName hasPrefix:@"SF"]) {
        return;
    }
    
    NSString *bgPath = [[NSBundle mainBundle] pathForResource:[kBgImageName stringByDeletingPathExtension]
                                                       ofType:[kBgImageName pathExtension]];
    if (!bgPath) return;
    
    static const NSInteger kBgTag = 998877;
    UIImageView *bgView = [self.view viewWithTag:kBgTag];
    if (!bgView) {
        UIImage *img = [UIImage imageWithContentsOfFile:bgPath];
        if (!img) return;
        bgView = [[UIImageView alloc] initWithImage:img];
        bgView.tag = kBgTag;
        bgView.contentMode = UIViewContentModeScaleAspectFill;
        bgView.clipsToBounds = YES;
        bgView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        bgView.frame = self.view.bounds;
        [self.view insertSubview:bgView atIndex:0];
        self.view.backgroundColor = [UIColor clearColor];
    } else {
        bgView.frame = self.view.bounds;
    }
}
@end

// จุดเริ่มต้นเมื่อแอพโหลด .dylib นี้
__attribute__((constructor))
static void initUGCustomTweak(void) {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        swizzleMethod([UILabel class], @selector(setText:), @selector(ug_setText:));
        swizzleMethod([CAGradientLayer class], @selector(setColors:), @selector(ug_setColors:));
        swizzleMethod([UIViewController class], @selector(viewDidLayoutSubviews), @selector(ug_viewDidLayoutSubviews));
    });
}
