#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <mach/mach.h>
#import <mach/vm_map.h>

// ============================================================
// CONFIG & STATE
// ============================================================
static bool infiniteRevive = false;
static bool instantWin = false;
static bool maxHints = false;
static bool maxCoins = false;
static bool noAds = false;
static float scoreMultiplier = 1.0;
static bool isMenuOpen = false;

static UIWindow *textWindow = nil;
static UIWindow *menuWindow = nil;
static UIVisualEffectView *blurView = nil;

// ============================================================
// MEMORY SCANNER (Score Logic)
// ============================================================
static void scanMemoryForScore() {
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        while (YES) {
            if (scoreMultiplier <= 1.0) {
                [NSThread sleepForTimeInterval:1.0];
                continue;
            }
            
            @try {
                mach_port_t task = mach_task_self();
                vm_address_t address = 0;
                vm_size_t size = 0;
                natural_t depth = 0;
                struct vm_region_submap_info_64 info;
                mach_msg_type_number_t count = VM_REGION_SUBMAP_INFO_COUNT_64;

                while (vm_region_recurse_64(task, &address, &size, &depth, (vm_region_info_64_t)&info, &count) == KERN_SUCCESS) {
                    if (info.is_submap) {
                        depth++;
                    } else {
                        if (info.protection & VM_PROT_READ && info.protection & VM_PROT_WRITE) {
                            int *mem = (int *)address;
                            vm_size_t numInts = size / sizeof(int);
                            
                            for (vm_size_t i = 0; i < numInts; i++) {
                                int val = mem[i];
                                // Filter for score-like integers
                                if (val > 100 && val < 99999) {
                                    mem[i] = val * scoreMultiplier;
                                }
                            }
                        }
                    }
                    address += size;
                }
            } @catch (NSException *e) {}
            [NSThread sleepForTimeInterval:0.5];
        }
    });
}

// ============================================================
// THE GLASS MENU UI
// ============================================================
@interface PremiumMenu : NSObject
+ (void)toggle;
+ (void)handlePan:(UIPanGestureRecognizer *)gesture;
+ (UIView *)createCard:(CGRect)frame title:(NSString *)title tag:(NSInteger)tag;
+ (void)toggleState:(UISwitch *)sender;
+ (void)sliderChanged:(UISlider *)sender;
@end

@implementation PremiumMenu

+ (void)toggle {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (!menuWindow) {
            [self setupMenu];
        }
        
        if (isMenuOpen) {
            // Close animation
            [UIView animateWithDuration:0.3 animations:^{
                menuWindow.alpha = 0.0;
                menuWindow.transform = CGAffineTransformMakeScale(0.8, 0.8);
            } completion:^(BOOL finished) {
                menuWindow.hidden = YES;
                isMenuOpen = NO;
            }];
        } else {
            // Open animation
            menuWindow.hidden = NO;
            menuWindow.transform = CGAffineTransformMakeScale(0.8, 0.8);
            menuWindow.alpha = 0.0;
            [UIView animateWithDuration:0.5 delay:0 usingSpringWithDamping:0.6 initialSpringVelocity:0.5 options:UIViewAnimationOptionAllowUserInteraction animations:^{
                menuWindow.transform = CGAffineTransformIdentity;
                menuWindow.alpha = 1.0;
            } completion:nil];
            isMenuOpen = YES;
        }
    });
}

+ (void)setupMenu {
    CGRect screen = [UIScreen mainScreen].bounds;
    CGFloat width = 300;
    CGFloat height = 500;
    
    menuWindow = [[UIWindow alloc] initWithFrame:CGRectMake((screen.size.width - width)/2, (screen.size.height - height)/2, width, height)];
    menuWindow.windowLevel = UIWindowLevelAlert + 2;
    menuWindow.backgroundColor = [UIColor clearColor];
    
    UIBlurEffect *blur = [UIBlurEffect effectWithStyle:UIBlurEffectStyleDark];
    blurView = [[UIVisualEffectView alloc] initWithEffect:blur];
    blurView.frame = menuWindow.bounds;
    blurView.layer.cornerRadius = 24;
    blurView.clipsToBounds = YES;
    blurView.layer.borderWidth = 1.5;
    blurView.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.3].CGColor;
    [menuWindow addSubview:blurView];
    
    // Header
    UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, width, 60)];
    header.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.1];
    
    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(0, 15, width, 30)];
    title.text = @"minhtruong ios";
    title.textColor = [UIColor whiteColor];
    title.font = [UIFont fontWithName:@"SFProRounded-Heavy" size:20] ?: [UIFont boldSystemFontOfSize:20];
    title.textAlignment = NSTextAlignmentCenter;
    title.layer.shadowColor = [UIColor cyanColor].CGColor;
    title.layer.shadowRadius = 8.0;
    title.layer.shadowOpacity = 1.0;
    title.layer.shadowOffset = CGSizeZero;
    [header addSubview:title];
    
    [blurView.contentView addSubview:header];
    
    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePan:)];
    [header addGestureRecognizer:pan];
    
    // Cards
    [blurView.contentView addSubview:[self createCard:CGRectMake(15, 70, width-30, 50) title:@"Infinite Revive" tag:1]];
    [blurView.contentView addSubview:[self createCard:CGRectMake(15, 130, width-30, 50) title:@"Instant Win" tag:2]];
    [blurView.contentView addSubview:[self createCard:CGRectMake(15, 190, width-30, 50) title:@"Max Hints" tag:3]];
    [blurView.contentView addSubview:[self createCard:CGRectMake(15, 250, width-30, 50) title:@"Max Coins" tag:4]];
    [blurView.contentView addSubview:[self createCard:CGRectMake(15, 310, width-30, 50) title:@"No Ads" tag:5]];
    
    // Slider Card
    UIView *sliderCard = [[UIView alloc] initWithFrame:CGRectMake(15, 370, width-30, 80)];
    sliderCard.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.08];
    sliderCard.layer.cornerRadius = 12;
    sliderCard.layer.borderWidth = 1.0;
    sliderCard.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.15].CGColor;
    
    UILabel *sLbl = [[UILabel alloc] initWithFrame:CGRectMake(15, 10, 200, 20)];
    sLbl.text = @"Score Multiplier";
    sLbl.textColor = [UIColor whiteColor];
    sLbl.font = [UIFont boldSystemFontOfSize:14];
    [sliderCard addSubview:sLbl];
    
    UISlider *slider = [[UISlider alloc] initWithFrame:CGRectMake(15, 40, width-60, 30)];
    slider.minimumValue = 1.0;
    slider.maximumValue = 9999.0;
    slider.tintColor = [UIColor cyanColor];
    [slider addTarget:self action:@selector(sliderChanged:) forControlEvents:UIControlEventValueChanged];
    [sliderCard addSubview:slider];
    [blurView.contentView addSubview:sliderCard];
    
    menuWindow.hidden = YES;
}

+ (UIView *)createCard:(CGRect)frame title:(NSString *)title tag:(NSInteger)tag {
    UIView *card = [[UIView alloc] initWithFrame:frame];
    card.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.08];
    card.layer.cornerRadius = 12;
    card.layer.borderWidth = 1.0;
    card.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.15].CGColor;
    
    UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(15, 0, 200, 50)];
    lbl.text = title;
    lbl.textColor = [UIColor whiteColor];
    lbl.font = [UIFont boldSystemFontOfSize:15];
    [card addSubview:lbl];
    
    UISwitch *sw = [[UISwitch alloc] initWithFrame:CGRectMake(230, 10, 50, 30)];
    sw.onTintColor = [UIColor cyanColor];
    sw.tag = tag;
    [sw addTarget:self action:@selector(toggleState:) forControlEvents:UIControlEventValueChanged];
    [card addSubview:sw];
    
    return card;
}

+ (void)handlePan:(UIPanGestureRecognizer *)gesture {
    CGPoint translation = [gesture translationInView:menuWindow.superview];
    CGPoint newCenter = CGPointMake(menuWindow.center.x + translation.x, menuWindow.center.y + translation.y);
    CGRect screen = [UIScreen mainScreen].bounds;
    
    CGFloat halfWidth = menuWindow.bounds.size.width / 2;
    CGFloat halfHeight = menuWindow.bounds.size.height / 2;
    
    newCenter.x = MAX(halfWidth, MIN(screen.size.width - halfWidth, newCenter.x));
    newCenter.y = MAX(halfHeight, MIN(screen.size.height - halfHeight, newCenter.y));
    
    menuWindow.center = newCenter;
    [gesture setTranslation:CGPointZero inView:menuWindow.superview];
}

+ (void)toggleState:(UISwitch *)sender {
    if (sender.tag == 1) infiniteRevive = sender.isOn;
    if (sender.tag == 2) instantWin = sender.isOn;
    if (sender.tag == 3) maxHints = sender.isOn;
    if (sender.tag == 4) maxCoins = sender.isOn;
    if (sender.tag == 5) noAds = sender.isOn;
}

+ (void)sliderChanged:(UISlider *)sender {
    scoreMultiplier = sender.value;
}

@end

// ============================================================
// THE AURORA TEXT (Tap to Open)
// ============================================================
static void showAuroraText() {
    dispatch_async(dispatch_get_main_queue(), ^{
        @try {
            static BOOL created = NO;
            if (created) return;
            created = YES;
            
            textWindow = [[UIWindow alloc] initWithFrame:CGRectMake(0, [UIScreen mainScreen].bounds.size.height - 80, [UIScreen mainScreen].bounds.size.width, 40)];
            textWindow.windowLevel = UIWindowLevelAlert;
            textWindow.backgroundColor = [UIColor clearColor];
            textWindow.userInteractionEnabled = YES; // ENABLE TOUCH
            
            // Add Tap Gesture
            UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:NSClassFromString(@"PremiumMenu") action:@selector(toggle)];
            [textWindow addGestureRecognizer:tap];
            
            CATextLayer *textLayer = [CATextLayer layer];
            textLayer.frame = textWindow.bounds;
            textLayer.string = @"minhtruong ios";
            textLayer.fontSize = 24;
            textLayer.alignmentMode = kCAAlignmentCenter;
            textLayer.contentsScale = [UIScreen mainScreen].scale;
            
            UIFont *font = [UIFont fontWithName:@"SFProRounded-Bold" size:24];
            if (!font) font = [UIFont boldSystemFontOfSize:24];
            CGFontRef fontRef = CGFontCreateWithFontName((__bridge CFStringRef)font.fontName);
            textLayer.font = fontRef;
            
            CAGradientLayer *gradient = [CAGradientLayer layer];
            gradient.frame = textWindow.bounds;
            gradient.startPoint = CGPointMake(0, 0.5);
            gradient.endPoint = CGPointMake(1, 0.5);
            gradient.colors = @[
                (id)[UIColor cyanColor].CGColor,
                (id)[UIColor purpleColor].CGColor,
                (id)[UIColor blueColor].CGColor,
                (id)[UIColor magentaColor].CGColor,
                (id)[UIColor greenColor].CGColor,
                (id)[UIColor cyanColor].CGColor
            ];
            gradient.locations = @[@0.0, @0.2, @0.4, @0.6, @0.8, @1.0];
            
            CABasicAnimation *wave = [CABasicAnimation animationWithKeyPath:@"locations"];
            wave.fromValue = @[@0.0, @0.2, @0.4, @0.6, @0.8, @1.0];
            wave.toValue = @[@-0.5, @-0.3, @-0.1, @0.1, @0.3, @0.5];
            wave.duration = 3.0;
            wave.repeatCount = HUGE_VALF;
            [gradient addAnimation:wave forKey:@"aurora"];
            
            textLayer.mask = gradient;
            textLayer.shadowColor = [UIColor whiteColor].CGColor;
            textLayer.shadowRadius = 12.0;
            textLayer.shadowOpacity = 0.8;
            textLayer.shadowOffset = CGSizeZero;
            
            [textWindow.layer addSublayer:textLayer];
            textWindow.hidden = NO;
        } @catch (NSException *e) {}
    });
}

// ============================================================
// SMART HOOKS (NSUserDefaults)
// ============================================================
static id (*orig_objectForKey)(id, SEL, NSString *);
static id new_objectForKey(id self, SEL _cmd, NSString *key) {
    @try {
        NSString *k = [key lowercaseString];
        if (maxCoins && [k containsString:@"coin"]) return @(9999999);
        if (maxHints && [k containsString:@"hint"]) return @(999);
        if (noAds && [k containsString:@"ad"]) return @(1);
    } @catch (NSException *e) {}
    return orig_objectForKey(self, _cmd, key);
}

// ============================================================
// INIT
// ============================================================
static void (*orig_viewDidAppear)(id, SEL, BOOL);
static void new_viewDidAppear(id self, SEL _cmd, BOOL animated) {
    orig_viewDidAppear(self, _cmd, animated);
    showAuroraText();
}

__attribute__((constructor))
static void init() {
    @try {
        Class userDefaultsClass = NSClassFromString(@"NSUserDefaults");
        if (userDefaultsClass) {
            Method objForKey = class_getInstanceMethod(userDefaultsClass, @selector(objectForKey:));
            if (objForKey) {
                orig_objectForKey = (void *)method_getImplementation(objForKey);
                method_setImplementation(objForKey, (IMP)new_objectForKey);
            }
        }
        
        Method vda = class_getInstanceMethod([UIViewController class], @selector(viewDidAppear:));
        if (vda) {
            orig_viewDidAppear = (void *)method_getImplementation(vda);
            method_setImplementation(vda, (IMP)new_viewDidAppear);
        }
        
        scanMemoryForScore();
    } @catch (NSException *e) {}
}
