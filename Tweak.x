#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <mach/mach.h>
#import <mach/vm_map.h>
#import <math.h>

// ============================================================
// THEME & CONFIG STATE
// ============================================================
typedef NS_ENUM(NSInteger, ModThemeType) {
    ModThemeGlass = 0,
    ModThemeCyberpunk = 1,
    ModThemeMinimalist = 2
};

static bool infiniteRevive = false;
static bool instantWin = false;
static bool autoClear = false;
static bool maxHints = false;
static bool maxCoins = false;
static bool noAds = false;
static bool unlockPremium = false;
static bool unlockAllLevels = false;
static bool autoWinAdventure = false;
static float scoreMultiplier = 1.0f;

static ModThemeType currentTheme = ModThemeGlass;
static bool rgbGlowText = true;
static float rgbWaveSpeed = 3.0f;
static float menuOpacity = 0.85f;

static NSString *const kKeyRevive           = @"mt_bb_revive_ult";
static NSString *const kKeyWin              = @"mt_bb_win_ult";
static NSString *const kKeyAutoClear        = @"mt_bb_autoclear_ult";
static NSString *const kKeyHints            = @"mt_bb_hints_ult";
static NSString *const kKeyCoins            = @"mt_bb_coins_ult";
static NSString *const kKeyNoAds            = @"mt_bb_noads_ult";
static NSString *const kKeyPremium          = @"mt_bb_premium_ult";
static NSString *const kKeyUnlockLevels     = @"mt_bb_unlock_levels_ult";
static NSString *const kKeyAutoWinAdventure = @"mt_bb_autowin_adv_ult";
static NSString *const kKeyScoreMult        = @"mt_bb_score_mult_ult";
static NSString *const kKeyTheme            = @"mt_bb_theme_ult";
static NSString *const kKeyRgbGlow          = @"mt_bb_rgb_glow_ult";
static NSString *const kKeyRgbSpeed         = @"mt_bb_rgb_speed_ult";
static NSString *const kKeyOpacity          = @"mt_bb_opacity_ult";

static NSString *const kScoreKeyPrefix      = @"mt_bb_raw_score_";

static void loadConfig(void) {
    @try {
        NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
        if (!d) return;

        infiniteRevive = [d boolForKey:kKeyRevive];
        instantWin = [d boolForKey:kKeyWin];
        autoClear = [d boolForKey:kKeyAutoClear];
        maxHints = [d boolForKey:kKeyHints];
        maxCoins = [d boolForKey:kKeyCoins];
        noAds = [d boolForKey:kKeyNoAds];
        unlockPremium = [d boolForKey:kKeyPremium];
        unlockAllLevels = [d boolForKey:kKeyUnlockLevels];
        autoWinAdventure = [d boolForKey:kKeyAutoWinAdventure];

        if ([d objectForKey:kKeyScoreMult]) {
            scoreMultiplier = [d floatForKey:kKeyScoreMult];
        } else {
            scoreMultiplier = 1.0f;
        }
        if (scoreMultiplier < 1.0f) scoreMultiplier = 1.0f;
        if (scoreMultiplier > 9999.0f) scoreMultiplier = 9999.0f;

        if ([d objectForKey:kKeyTheme]) {
            NSInteger rawTheme = [d integerForKey:kKeyTheme];
            if (rawTheme >= ModThemeGlass && rawTheme <= ModThemeMinimalist) {
                currentTheme = (ModThemeType)rawTheme;
            } else {
                currentTheme = ModThemeGlass;
            }
        } else {
            currentTheme = ModThemeGlass;
        }

        rgbGlowText = [d objectForKey:kKeyRgbGlow] ? [d boolForKey:kKeyRgbGlow] : YES;

        if ([d objectForKey:kKeyRgbSpeed]) {
            rgbWaveSpeed = [d floatForKey:kKeyRgbSpeed];
        } else {
            rgbWaveSpeed = 3.0f;
        }
        if (rgbWaveSpeed < 0.25f) rgbWaveSpeed = 0.25f;
        if (rgbWaveSpeed > 8.0f) rgbWaveSpeed = 8.0f;

        if ([d objectForKey:kKeyOpacity]) {
            menuOpacity = [d floatForKey:kKeyOpacity];
        } else {
            menuOpacity = (currentTheme == ModThemeGlass) ? 0.85f : 0.95f;
        }
        if (menuOpacity < 0.35f) menuOpacity = 0.35f;
        if (menuOpacity > 1.0f) menuOpacity = 1.0f;
    } @catch (__unused NSException *e) {}
}

static void saveConfig(void) {
    @try {
        NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
        if (!d) return;

        [d setBool:infiniteRevive forKey:kKeyRevive];
        [d setBool:instantWin forKey:kKeyWin];
        [d setBool:autoClear forKey:kKeyAutoClear];
        [d setBool:maxHints forKey:kKeyHints];
        [d setBool:maxCoins forKey:kKeyCoins];
        [d setBool:noAds forKey:kKeyNoAds];
        [d setBool:unlockPremium forKey:kKeyPremium];
        [d setBool:unlockAllLevels forKey:kKeyUnlockLevels];
        [d setBool:autoWinAdventure forKey:kKeyAutoWinAdventure];
        [d setFloat:scoreMultiplier forKey:kKeyScoreMult];
        [d setInteger:(NSInteger)currentTheme forKey:kKeyTheme];
        [d setBool:rgbGlowText forKey:kKeyRgbGlow];
        [d setFloat:rgbWaveSpeed forKey:kKeyRgbSpeed];
        [d setFloat:menuOpacity forKey:kKeyOpacity];
        [d synchronize];
    } @catch (__unused NSException *e) {}
}

// ============================================================
// THEME PALETTE HELPERS
// ============================================================
static UIColor *themeSurfaceColor(void) {
    CGFloat alpha = (currentTheme == ModThemeGlass) ? MIN(menuOpacity, 0.85f) : menuOpacity;
    switch (currentTheme) {
        case ModThemeCyberpunk:
            return [UIColor colorWithRed:0.04f green:0.04f blue:0.07f alpha:alpha];
        case ModThemeMinimalist:
            return [UIColor colorWithRed:0.97f green:0.97f blue:0.98f alpha:alpha];
        case ModThemeGlass:
        default:
            return [UIColor colorWithRed:0.09f green:0.10f blue:0.14f alpha:alpha];
    }
}

static UIColor *themeHeaderColor(void) {
    switch (currentTheme) {
        case ModThemeCyberpunk:
            return [UIColor colorWithRed:1.0f green:0.08f blue:0.55f alpha:0.10f];
        case ModThemeMinimalist:
            return [UIColor colorWithRed:0.91f green:0.92f blue:0.94f alpha:0.85f];
        case ModThemeGlass:
        default:
            return [UIColor colorWithWhite:1.0f alpha:0.06f];
    }
}

static UIColor *themeCardColor(void) {
    switch (currentTheme) {
        case ModThemeCyberpunk:
            return [UIColor colorWithRed:0.08f green:0.09f blue:0.15f alpha:0.92f];
        case ModThemeMinimalist:
            return [UIColor colorWithWhite:1.0f alpha:0.95f];
        case ModThemeGlass:
        default:
            return [UIColor colorWithWhite:1.0f alpha:0.07f];
    }
}

static UIColor *themeBorderColor(void) {
    switch (currentTheme) {
        case ModThemeCyberpunk:
            return [UIColor colorWithRed:0.0f green:0.95f blue:1.0f alpha:0.85f];
        case ModThemeMinimalist:
            return [UIColor colorWithRed:0.80f green:0.82f blue:0.86f alpha:0.90f];
        case ModThemeGlass:
        default:
            return [UIColor colorWithWhite:1.0f alpha:0.28f];
    }
}

static UIColor *themeCardBorderColor(void) {
    switch (currentTheme) {
        case ModThemeCyberpunk:
            return [UIColor colorWithRed:1.0f green:0.12f blue:0.58f alpha:0.55f];
        case ModThemeMinimalist:
            return [UIColor colorWithRed:0.84f green:0.85f blue:0.88f alpha:0.80f];
        case ModThemeGlass:
        default:
            return [UIColor colorWithWhite:1.0f alpha:0.12f];
    }
}

static UIColor *themePrimaryTextColor(void) {
    switch (currentTheme) {
        case ModThemeMinimalist:
            return [UIColor colorWithRed:0.08f green:0.09f blue:0.12f alpha:1.0f];
        case ModThemeCyberpunk:
        case ModThemeGlass:
        default:
            return [UIColor whiteColor];
    }
}

static UIColor *themeSecondaryTextColor(void) {
    switch (currentTheme) {
        case ModThemeMinimalist:
            return [UIColor colorWithRed:0.38f green:0.40f blue:0.46f alpha:1.0f];
        case ModThemeCyberpunk:
            return [UIColor colorWithRed:0.55f green:0.88f blue:1.0f alpha:0.85f];
        case ModThemeGlass:
        default:
            return [UIColor colorWithWhite:0.75f alpha:1.0f];
    }
}

static UIColor *themeAccentColor(void) {
    switch (currentTheme) {
        case ModThemeCyberpunk:
            return [UIColor colorWithRed:1.0f green:0.10f blue:0.60f alpha:1.0f];
        case ModThemeMinimalist:
            return [UIColor colorWithRed:0.10f green:0.45f blue:0.95f alpha:1.0f];
        case ModThemeGlass:
        default:
            return [UIColor cyanColor];
    }
}

// ============================================================
// VECTOR ICONS
// ============================================================
static CAShapeLayer *createIconLayer(NSInteger type, CGRect rect, UIColor *color) {
    CAShapeLayer *layer = [CAShapeLayer layer];
    layer.frame = rect;
    UIBezierPath *path = [UIBezierPath bezierPath];
    CGFloat w = rect.size.width;
    CGFloat h = rect.size.height;

    if (type == 0) {
        [path moveToPoint:CGPointMake(w * 0.62f, h * 0.05f)];
        [path addLineToPoint:CGPointMake(w * 0.22f, h * 0.56f)];
        [path addLineToPoint:CGPointMake(w * 0.50f, h * 0.56f)];
        [path addLineToPoint:CGPointMake(w * 0.38f, h * 0.95f)];
        [path addLineToPoint:CGPointMake(w * 0.78f, h * 0.44f)];
        [path addLineToPoint:CGPointMake(w * 0.50f, h * 0.44f)];
        [path closePath];
    } else if (type == 1) {
        CGPoint center = CGPointMake(w * 0.5f, h * 0.5f);
        CGFloat outerR = MIN(w, h) * 0.34f;
        CGFloat innerR = MIN(w, h) * 0.14f;
        [path addArcWithCenter:center radius:outerR startAngle:0 endAngle:(CGFloat)(M_PI * 2.0) clockwise:YES];
        [path moveToPoint:CGPointMake(center.x + innerR, center.y)];
        [path addArcWithCenter:center radius:innerR startAngle:0 endAngle:(CGFloat)(M_PI * 2.0) clockwise:NO];
        for (int i = 0; i < 4; i++) {
            CGFloat angle = (CGFloat)(i * M_PI_2);
            CGFloat x1 = center.x + cosf(angle) * outerR;
            CGFloat y1 = center.y + sinf(angle) * outerR;
            CGFloat x2 = center.x + cosf(angle) * (outerR + MIN(w, h) * 0.11f);
            CGFloat y2 = center.y + sinf(angle) * (outerR + MIN(w, h) * 0.11f);
            [path moveToPoint:CGPointMake(x1, y1)];
            [path addLineToPoint:CGPointMake(x2, y2)];
        }
    } else {
        CGPoint center = CGPointMake(w * 0.5f, h * 0.5f);
        [path addArcWithCenter:center radius:MIN(w, h) * 0.38f startAngle:0 endAngle:(CGFloat)(M_PI * 2.0) clockwise:YES];
        [path moveToPoint:CGPointMake(w * 0.5f, h * 0.30f)];
        [path addLineToPoint:CGPointMake(w * 0.5f, h * 0.32f)];
        [path moveToPoint:CGPointMake(w * 0.5f, h * 0.44f)];
        [path addLineToPoint:CGPointMake(w * 0.5f, h * 0.72f)];
    }

    layer.path = path.CGPath;
    layer.strokeColor = color.CGColor;
    layer.fillColor = [UIColor clearColor].CGColor;
    layer.lineWidth = 2.0f;
    layer.lineCap = kCALineCapRound;
    layer.lineJoin = kCALineJoinRound;
    return layer;
}

// ============================================================
// KEY CLASSIFICATION
// ============================================================
static BOOL isCoinKey(NSString *key) {
    if (![key isKindOfClass:[NSString class]] || key.length == 0) return NO;
    NSString *lower = key.lowercaseString;
    return ([lower containsString:@"coin"] || [lower containsString:@"gold"] ||
            [lower containsString:@"gem"] || [lower containsString:@"diamond"] ||
            [lower containsString:@"currency"] || [lower containsString:@"token"]);
}

static BOOL isHintKey(NSString *key) {
    if (![key isKindOfClass:[NSString class]] || key.length == 0) return NO;
    NSString *lower = key.lowercaseString;
    return ([lower containsString:@"hint"] || [lower containsString:@"hammer"] ||
            [lower containsString:@"bomb"] || [lower containsString:@"refresh"] ||
            [lower containsString:@"booster"] || [lower containsString:@"tip"]);
}

static BOOL isReviveKey(NSString *key) {
    if (![key isKindOfClass:[NSString class]] || key.length == 0) return NO;
    NSString *lower = key.lowercaseString;
    return ([lower containsString:@"revive"] || [lower containsString:@"life"] ||
            [lower containsString:@"lives"] || [lower containsString:@"heart"] ||
            [lower containsString:@"continue"]);
}

static BOOL isAdOrPremiumKey(NSString *key) {
    if (![key isKindOfClass:[NSString class]] || key.length == 0) return NO;
    NSString *lower = key.lowercaseString;
    return ([lower containsString:@"noad"] || [lower containsString:@"no_ad"] ||
            [lower containsString:@"remove_ad"] || [lower containsString:@"ads_removed"] ||
            [lower containsString:@"vip"] || [lower containsString:@"premium"] ||
            [lower containsString:@"pro"] || [lower containsString:@"unlock_all"]);
}

static BOOL isAdventureLevelKey(NSString *key) {
    if (![key isKindOfClass:[NSString class]] || key.length == 0) return NO;
    if ([key hasPrefix:kScoreKeyPrefix]) return NO;
    NSString *lower = key.lowercaseString;
    return ([lower containsString:@"level"] ||
            [lower containsString:@"progress"] ||
            [lower containsString:@"adventure"]);
}

static BOOL isScoreKey(NSString *key) {
    if (![key isKindOfClass:[NSString class]] || key.length == 0) return NO;
    if ([key hasPrefix:kScoreKeyPrefix]) return NO;
    if (isAdventureLevelKey(key)) return NO;
    NSString *lower = key.lowercaseString;
    if (isCoinKey(key) || isHintKey(key) || isReviveKey(key)) return NO;
    return ([lower containsString:@"score"] || [lower containsString:@"point"] ||
            [lower isEqualToString:@"best"] || [lower containsString:@"highscore"] ||
            [lower containsString:@"high_score"] || [lower containsString:@"combo"]);
}

static NSInteger clampedMaxCheatValue(void) {
    return 99999999;
}

static NSInteger adventureUnlockValue(void) {
    return 999;
}

static NSInteger applyScoreMultiplierInternal(NSUserDefaults *defaults, NSString *key, NSInteger rawValue) {
    if (rawValue <= 0) return rawValue;
    NSString *shadowKey = [kScoreKeyPrefix stringByAppendingString:key];

    NSInteger prevRaw = 0;
    NSInteger prevScaled = 0;
    if ([defaults objectForKey:shadowKey]) {
        id savedRaw = [defaults objectForKey:shadowKey];
        if ([savedRaw respondsToSelector:@selector(integerValue)]) {
            prevRaw = [savedRaw integerValue];
        }
    }
    if ([defaults objectForKey:key]) {
        id savedScaled = [defaults objectForKey:key];
        if ([savedScaled respondsToSelector:@selector(integerValue)]) {
            prevScaled = [savedScaled integerValue];
        }
    }

    NSInteger delta = rawValue - prevRaw;
    NSInteger computed = 0;

    if (delta > 0 && prevScaled > 0) {
        double scaledDelta = (double)delta * (double)scoreMultiplier;
        double total = (double)prevScaled + scaledDelta;
        if (total > (double)NSIntegerMax) total = (double)NSIntegerMax;
        computed = (NSInteger)llround(total);
    } else {
        double total = (double)rawValue * (double)scoreMultiplier;
        if (total > (double)NSIntegerMax) total = (double)NSIntegerMax;
        computed = (NSInteger)llround(total);
    }

    if (computed < rawValue) computed = rawValue;
    return computed;
}

// ============================================================
// BACKGROUND RAM SCANNER (vm_* functions)
// ============================================================
static volatile BOOL isMemoryScannerRunning = NO;

static void scanAndScaleReadableWritableInt32Regions(void) {
    @try {
        if (scoreMultiplier <= 1.0f) return;

        task_t selfTask = mach_task_self();
        if (selfTask == MACH_PORT_NULL) return;

        vm_address_t address = 0;
        vm_size_t regionSize = 0;
        natural_t depth = 0;

        while (true) {
            vm_region_submap_info_data_64_t info;
            mach_msg_type_number_t infoCount = VM_REGION_SUBMAP_INFO_COUNT_64;

            kern_return_t kr = vm_region_recurse_64(
                selfTask,
                &address,
                &regionSize,
                &depth,
                (vm_region_recurse_info_t)&info,
                &infoCount
            );
            if (kr != KERN_SUCCESS) {
                break;
            }

            if (info.is_submap) {
                depth++;
                continue;
            }

            BOOL readableWritable = ((info.protection & VM_PROT_READ) != 0) &&
                                    ((info.protection & VM_PROT_WRITE) != 0);
            BOOL safeRegionSize = (regionSize > 0) && (regionSize <= (16ULL * 1024ULL * 1024ULL));

            if (readableWritable && safeRegionSize) {
                vm_offset_t mappedData = 0;
                mach_msg_type_number_t dataCount = 0;

                kern_return_t rkr = vm_read(
                    selfTask,
                    address,
                    regionSize,
                    &mappedData,
                    &dataCount
                );

                if (rkr == KERN_SUCCESS && mappedData != 0 && dataCount >= sizeof(int32_t)) {
                    @try {
                        const int32_t *values = (const int32_t *)(uintptr_t)mappedData;
                        size_t count = (size_t)dataCount / sizeof(int32_t);

                        for (size_t idx = 0; idx < count; idx++) {
                            int32_t val = values[idx];
                            if (val >= 10 && val <= 999999) {
                                double scaled = (double)val * (double)scoreMultiplier;
                                if (scaled > (double)INT32_MAX) {
                                    scaled = (double)INT32_MAX;
                                }
                                int32_t newVal = (int32_t)llround(scaled);
                                if (newVal > val) {
                                    vm_address_t targetAddr = address + (vm_address_t)(idx * sizeof(int32_t));
                                    vm_write(
                                        selfTask,
                                        targetAddr,
                                        (vm_offset_t)&newVal,
                                        (mach_msg_type_number_t)sizeof(int32_t)
                                    );
                                }
                            }
                        }
                    } @catch (__unused NSException *innerEx) {}

                    vm_deallocate(selfTask, mappedData, (vm_size_t)dataCount);
                }
            }

            address += regionSize;
            if (address == 0) {
                break;
            }
        }
    } @catch (__unused NSException *e) {}
}

static void startBackgroundMemoryScannerThread(void) {
    @try {
        if (isMemoryScannerRunning) return;
        isMemoryScannerRunning = YES;

        dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
            while (true) {
                @try {
                    if (scoreMultiplier > 1.0f) {
                        scanAndScaleReadableWritableInt32Regions();
                    }
                } @catch (__unused NSException *loopEx) {}
                [NSThread sleepForTimeInterval:1.5];
            }
        });
    } @catch (__unused NSException *e) {}
}

// ============================================================
// MENU VIEW
// ============================================================
@interface ProMenuView : UIView
@property (nonatomic, strong) UIView *solidBg;
@property (nonatomic, strong) UIView *headerView;
@property (nonatomic, strong) UIScrollView *contentScroll;
@property (nonatomic, strong) NSMutableArray<UIButton *> *tabButtons;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, assign) NSInteger currentTab;
@property (nonatomic, assign) CGPoint dragStartCenter;
- (void)applyThemeStyling;
- (void)animateIn;
- (void)animateOutWithCompletion:(void (^)(void))completion;
@end

@implementation ProMenuView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.currentTab = 0;
        self.tabButtons = [NSMutableArray array];
        [self setupUI];
        [self applyThemeStyling];
    }
    return self;
}

- (void)setupUI {
    CGFloat w = self.bounds.size.width;
    CGFloat h = self.bounds.size.height;

    self.solidBg = [[UIView alloc] initWithFrame:CGRectMake(0, 0, w, h)];
    self.solidBg.layer.cornerRadius = 20.0f;
    self.solidBg.clipsToBounds = YES;
    self.solidBg.layer.borderWidth = 1.5f;
    [self addSubview:self.solidBg];

    self.headerView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, w, 124.0f)];
    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePan:)];
    [self.headerView addGestureRecognizer:pan];
    [self.solidBg addSubview:self.headerView];

    self.titleLabel = [[UILabel alloc] initWithFrame:CGRectMake(12.0f, 12.0f, w - 24.0f, 30.0f)];
    self.titleLabel.text = @"minhtruong ios";
    self.titleLabel.font = [UIFont fontWithName:@"SFProRounded-Heavy" size:21.0f] ?: [UIFont boldSystemFontOfSize:21.0f];
    self.titleLabel.textAlignment = NSTextAlignmentCenter;
    [self.headerView addSubview:self.titleLabel];

    CGFloat tabWidth = w / 3.0f;
    NSArray<NSString *> *titles = @[@"Function", @"Settings", @"Info"];
    for (NSInteger i = 0; i < 3; i++) {
        UIButton *btn = [UIButton buttonWithType:UIButtonTypeCustom];
        btn.frame = CGRectMake(i * tabWidth, 64.0f, tabWidth, 52.0f);
        btn.tag = i;
        [btn addTarget:self action:@selector(tabTapped:) forControlEvents:UIControlEventTouchUpInside];

        CAShapeLayer *icon = createIconLayer(i, CGRectMake((tabWidth - 22.0f) * 0.5f, 4.0f, 22.0f, 22.0f), themeSecondaryTextColor());
        icon.name = @"icon";
        [btn.layer addSublayer:icon];

        UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(2.0f, 29.0f, tabWidth - 4.0f, 18.0f)];
        lbl.text = titles[i];
        lbl.font = [UIFont systemFontOfSize:11.0f weight:UIFontWeightBold];
        lbl.textAlignment = NSTextAlignmentCenter;
        lbl.tag = 100;
        [btn addSubview:lbl];

        [self.headerView addSubview:btn];
        [self.tabButtons addObject:btn];
    }

    self.contentScroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 124.0f, w, h - 124.0f)];
    self.contentScroll.showsVerticalScrollIndicator = YES;
    self.contentScroll.alwaysBounceVertical = YES;
    [self.solidBg addSubview:self.contentScroll];

    [self switchTab:0];
}

- (void)clampToSuperviewBounds {
    UIView *parent = self.superview;
    if (!parent) return;
    CGFloat margin = 8.0f;
    CGFloat halfW = self.bounds.size.width * 0.5f;
    CGFloat halfH = self.bounds.size.height * 0.5f;
    CGFloat minX = margin + halfW;
    CGFloat maxX = parent.bounds.size.width - margin - halfW;
    CGFloat minY = margin + halfH;
    CGFloat maxY = parent.bounds.size.height - margin - halfH;

    CGPoint c = self.center;
    if (maxX >= minX) {
        c.x = MIN(MAX(c.x, minX), maxX);
    } else {
        c.x = parent.bounds.size.width * 0.5f;
    }
    if (maxY >= minY) {
        c.y = MIN(MAX(c.y, minY), maxY);
    } else {
        c.y = parent.bounds.size.height * 0.5f;
    }
    self.center = c;
}

- (void)handlePan:(UIPanGestureRecognizer *)pan {
    UIView *parent = self.superview;
    if (!parent) return;

    if (pan.state == UIGestureRecognizerStateBegan) {
        self.dragStartCenter = self.center;
    } else if (pan.state == UIGestureRecognizerStateChanged) {
        CGPoint delta = [pan translationInView:parent];
        self.center = CGPointMake(self.dragStartCenter.x + delta.x, self.dragStartCenter.y + delta.y);
        [self clampToSuperviewBounds];
    } else if (pan.state == UIGestureRecognizerStateEnded || pan.state == UIGestureRecognizerStateCancelled) {
        [self clampToSuperviewBounds];
    }
}

- (void)updateTitleGlow {
    if (rgbGlowText) {
        UIColor *accent = themeAccentColor();
        self.titleLabel.layer.shadowColor = accent.CGColor;
        self.titleLabel.layer.shadowRadius = 8.0f;
        self.titleLabel.layer.shadowOpacity = 1.0f;
        self.titleLabel.layer.shadowOffset = CGSizeZero;

        [self.titleLabel.layer removeAnimationForKey:@"rgbGlow"];
        CABasicAnimation *colorAnim = [CABasicAnimation animationWithKeyPath:@"shadowColor"];
        colorAnim.fromValue = (id)[UIColor cyanColor].CGColor;
        colorAnim.toValue = (id)[UIColor magentaColor].CGColor;
        colorAnim.duration = MAX(0.25f, rgbWaveSpeed * 0.65f);
        colorAnim.autoreverses = YES;
        colorAnim.repeatCount = HUGE_VALF;
        [self.titleLabel.layer addAnimation:colorAnim forKey:@"rgbGlow"];
    } else {
        [self.titleLabel.layer removeAnimationForKey:@"rgbGlow"];
        self.titleLabel.layer.shadowColor = [UIColor clearColor].CGColor;
        self.titleLabel.layer.shadowOpacity = 0.0f;
        self.titleLabel.layer.shadowRadius = 0.0f;
    }
}

- (void)applyThemeStyling {
    self.solidBg.backgroundColor = themeSurfaceColor();
    self.solidBg.layer.borderColor = themeBorderColor().CGColor;
    self.headerView.backgroundColor = themeHeaderColor();
    self.titleLabel.textColor = themePrimaryTextColor();
    [self updateTitleGlow];
    [self refreshTabSelectionColors];
    [self switchTab:self.currentTab];
}

- (void)refreshTabSelectionColors {
    UIColor *activeColor = themeAccentColor();
    UIColor *inactiveColor = themeSecondaryTextColor();
    for (UIButton *btn in self.tabButtons) {
        BOOL active = (btn.tag == self.currentTab);
        UIColor *c = active ? activeColor : inactiveColor;
        UILabel *lbl = (UILabel *)[btn viewWithTag:100];
        lbl.textColor = c;
        for (CALayer *l in btn.layer.sublayers) {
            if ([l isKindOfClass:[CAShapeLayer class]] && [l.name isEqualToString:@"icon"]) {
                ((CAShapeLayer *)l).strokeColor = c.CGColor;
            }
        }
    }
}

- (void)tabTapped:(UIButton *)sender {
    [self switchTab:sender.tag];
}

- (void)switchTab:(NSInteger)tab {
    self.currentTab = tab;
    [self refreshTabSelectionColors];

    for (UIView *sub in self.contentScroll.subviews) {
        [sub removeFromSuperview];
    }

    if (tab == 0) {
        [self buildFunctionTab];
    } else if (tab == 1) {
        [self buildSettingsTab];
    } else {
        [self buildInfoTab];
    }
}

- (void)buildFunctionTab {
    CGFloat w = self.contentScroll.bounds.size.width;
    CGFloat cardW = w - 24.0f;
    CGFloat y = 8.0f;

    NSArray<NSDictionary *> *toggles = @[
        @{@"title": @"Infinite Revive",    @"on": @(infiniteRevive),    @"tag": @1},
        @{@"title": @"Instant Win",         @"on": @(instantWin),        @"tag": @2},
        @{@"title": @"Auto-Clear Rows",      @"on": @(autoClear),         @"tag": @6},
        @{@"title": @"Unlock All Levels",   @"on": @(unlockAllLevels),   @"tag": @8},
        @{@"title": @"Auto-Win Adventure",  @"on": @(autoWinAdventure),  @"tag": @9},
        @{@"title": @"Max Hints",            @"on": @(maxHints),          @"tag": @3},
        @{@"title": @"Max Coins",            @"on": @(maxCoins),          @"tag": @4},
        @{@"title": @"No Ads",               @"on": @(noAds),             @"tag": @5},
        @{@"title": @"Unlock Premium",      @"on": @(unlockPremium),     @"tag": @7}
    ];

    for (NSDictionary *item in toggles) {
        UIView *card = [self createToggleCard:CGRectMake(12.0f, y, cardW, 48.0f)
                                        title:item[@"title"]
                                         isOn:[item[@"on"] boolValue]
                                          tag:[item[@"tag"] integerValue]];
        [self.contentScroll addSubview:card];
        y += 56.0f;
    }

    UIView *multCard = [self makeBaseCard:CGRectMake(12.0f, y, cardW, 78.0f)];
    UILabel *sLbl = [[UILabel alloc] initWithFrame:CGRectMake(14.0f, 10.0f, cardW - 28.0f, 20.0f)];
    sLbl.text = [NSString stringWithFormat:@"Score Multiplier: %.0fx", scoreMultiplier];
    sLbl.textColor = themePrimaryTextColor();
    sLbl.font = [UIFont boldSystemFontOfSize:13.0f];
    sLbl.tag = 501;
    [multCard addSubview:sLbl];

    UISlider *slider = [[UISlider alloc] initWithFrame:CGRectMake(14.0f, 38.0f, cardW - 28.0f, 28.0f)];
    slider.minimumValue = 1.0f;
    slider.maximumValue = 9999.0f;
    slider.value = scoreMultiplier;
    slider.minimumTrackTintColor = themeAccentColor();
    slider.maximumTrackTintColor = themeSecondaryTextColor();
    [slider addTarget:self action:@selector(scoreSliderChanged:) forControlEvents:UIControlEventValueChanged];
    [multCard addSubview:slider];

    [self.contentScroll addSubview:multCard];
    y += 88.0f;

    self.contentScroll.contentSize = CGSizeMake(w, y + 10.0f);
}

- (void)buildSettingsTab {
    CGFloat w = self.contentScroll.bounds.size.width;
    CGFloat cardW = w - 24.0f;
    CGFloat y = 8.0f;

    UIView *themeCard = [self makeBaseCard:CGRectMake(12.0f, y, cardW, 82
