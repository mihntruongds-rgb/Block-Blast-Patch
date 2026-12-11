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
static bool isGlassTheme = true;
static bool rgbGlowText = true;
static float menuOpacity = 0.95;
static bool isAppActive = true;

static UIWindow *textWindow = nil;
static UIWindow *menuWindow = nil;

static void loadConfig() {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    infiniteRevive = [d boolForKey:@"mb_revive"];
    instantWin = [d boolForKey:@"mb_win"];
    maxHints = [d boolForKey:@"mb_hints"];
    maxCoins = [d boolForKey:@"mb_coins"];
    noAds = [d boolForKey:@"mb_ads"];
    scoreMultiplier = [d floatForKey:@"mb_score"];
    if (scoreMultiplier < 1.0) scoreMultiplier = 1.0;
    isGlassTheme = [d objectForKey:@"mb_theme"] ? [d boolForKey:@"mb_theme"] : YES;
    rgbGlowText = [d objectForKey:@"mb_rgb"] ? [d boolForKey:@"mb_rgb"] : YES;
    menuOpacity = [d objectForKey:@"mb_opacity"] ? [d floatForKey:@"mb_opacity"] : 0.95;
}

static void saveConfig() {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    [d setBool:infiniteRevive forKey:@"mb_revive"];
    [d setBool:instantWin forKey:@"mb_win"];
    [d setBool:maxHints forKey:@"mb_hints"];
    [d setBool:maxCoins forKey:@"mb_coins"];
    [d setBool:noAds forKey:@"mb_ads"];
    [d setFloat:scoreMultiplier forKey:@"mb_score"];
    [d setBool:isGlassTheme forKey:@"mb_theme"];
    [d setBool:rgbGlowText forKey:@"mb_rgb"];
    [d setFloat:menuOpacity forKey:@"mb_opacity"];
    [d synchronize];
}

// ============================================================
// MEMORY SCANNER
// ============================================================
static void scanMemoryForScore() {
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        while (YES) {
            if (!isAppActive || scoreMultiplier <= 1.0) {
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
                    if (info.is_submap) { depth++; }
                    else {
                        if (info.protection & VM_PROT_READ && info.protection & VM_PROT_WRITE) {
                            int *mem = (int *)address;
                            vm_size_t numInts = size / sizeof(int);
                            for (vm_size_t i = 0; i < numInts; i++) {
                                if (mem[i] > 10 && mem[i] < 99999) {
                                    mem[i] = mem[i] * scoreMultiplier;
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
// VECTOR ICONS
// ============================================================
static CAShapeLayer* createIconLayer(int type, CGRect rect, UIColor *color) {
    CAShapeLayer *layer = [CAShapeLayer layer];
    UIBezierPath *path = [UIBezierPath bezierPath];
    CGFloat w = rect.size.width;
    CGFloat h = rect.size.height;
    if (type == 0) {
        [path moveToPoint:CGPointMake(w*0.6, 0)]; [path addLineToPoint:CGPointMake(w*0.2, h*0.55)];
        [path addLineToPoint:CGPointMake(w*0.5, h*0.55)]; [path addLineToPoint:CGPointMake(w*0.4, h)];
        [path addLineToPoint:CGPointMake(w*0.8, h*0.45)]; [path addLineToPoint:CGPointMake(w*0.5, h*0.45)];
        [path closePath];
    } else if (type == 1) {
        [path addArcWithCenter:CGPointMake(w/2, h/2) radius:w*0.3 startAngle:0 endAngle:M_PI*2 clockwise:YES];
        [path addArcWithCenter:CGPointMake(w/2, h/2) radius:w*0.15 startAngle:0 endAngle:M_PI*2 clockwise:NO];
    } else if (type == 2) {
        [path addArcWithCenter:CGPointMake(w/2, h*0.2) radius:w*0.1 startAngle:0 endAngle:M_PI*2 clockwise:YES];
        [path moveToPoint:CGPointMake(w*0.5, h*0.4)]; [path addLineToPoint:CGPointMake(w*0.5, h*0.8)];
    }
    layer.path = path.CGPath;
    layer.strokeColor = color.CGColor;
    layer.fillColor = [UIColor clearColor].CGColor;
    layer.lineWidth = 2.0;
    layer.lineCap = kCALineCapRound;
    layer.lineJoin = kCALineJoinRound;
    return layer;
}

// ============================================================
// MENU VIEW CONTROLLER
// ============================================================
@interface ProMenuVC : UIViewController
@property (nonatomic, strong) UIView *contentContainer;
@property (nonatomic, strong) UIVisualEffectView *blurView;
@property (nonatomic, strong) UIView *solidBg;
@property (nonatomic, strong) NSMutableArray *tabButtons;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, assign) NSInteger currentTab;
@end

@implementation ProMenuVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor clearColor];
    self.currentTab = 0;
    [self setupUI];
}

- (void)setupUI {
    self.blurView = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleDark]];
    self.blurView.frame = self.view.bounds;
    self.blurView.layer.cornerRadius = 20;
    self.blurView.clipsToBounds = YES;
    self.blurView.layer.borderWidth = 1.0;
    self.blurView.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.2].CGColor;
    
    self.solidBg = [[UIView alloc] initWithFrame:self.view.bounds];
    self.solidBg.backgroundColor = [UIColor colorWithRed:0.08 green:0.08 blue:0.12 alpha:menuOpacity];
    self.solidBg.layer.cornerRadius = 20;
    self.solidBg.clipsToBounds = YES;
    
    [self.view addSubview:self.solidBg];
    [self.view addSubview:self.blurView];
    [self updateTheme];
    
    UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.view.bounds.size.width, 130)];
    header.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.03];
    
    self.titleLabel = [[UILabel alloc] initWithFrame:CGRectMake(0, 15, self.view.bounds.size.width, 30)];
    self.titleLabel.text = @"minhtruong ios";
    self.titleLabel.textColor = [UIColor whiteColor];
    self.titleLabel.font = [UIFont fontWithName:@"SFProRounded-Heavy" size:22] ?: [UIFont boldSystemFontOfSize:22];
    self.titleLabel.textAlignment = NSTextAlignmentCenter;
    [self updateTitleGlow];
    [header addSubview:self.titleLabel];
    
    self.tabButtons = [NSMutableArray array];
    CGFloat tabWidth = self.view.bounds.size.width / 3.0;
    
    for (int i = 0; i < 3; i++) {
        UIButton *btn = [UIButton buttonWithType:UIButtonTypeCustom];
        btn.frame = CGRectMake(i * tabWidth, 70, tabWidth, 50);
        btn.tag = i;
        [btn addTarget:self action:@selector(tabTapped:) forControlEvents:UIControlEventTouchUpInside];
        
        CAShapeLayer *icon = createIconLayer(i, CGRectMake(tabWidth/2 - 10, 8, 20, 20), [UIColor grayColor]);
        icon.name = @"icon";
        [btn.layer addSublayer:icon];
        
        UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(0, 30, tabWidth, 15)];
        lbl.text = @[@"Function", @"Setting", @"Info"][i];
        lbl.textColor = [UIColor grayColor];
        lbl.font = [UIFont systemFontOfSize:11 weight:UIFontWeightBold];
        lbl.textAlignment = NSTextAlignmentCenter;
        lbl.tag = 100;
        [btn addSubview:lbl];
        
        [header addSubview:btn];
        [self.tabButtons addObject:btn];
    }
    
    [self.view addSubview:header];
    
    self.contentContainer = [[UIView alloc] initWithFrame:CGRectMake(0, 130, self.view.bounds.size.width, self.view.bounds.size.height - 130)];
    [self.view addSubview:self.contentContainer];
    
    [self switchTab:0];
}

- (void)updateTheme {
    self.blurView.hidden = !isGlassTheme;
    self.solidBg.hidden = isGlassTheme;
    self.solidBg.backgroundColor = [UIColor colorWithRed:0.08 green:0.08 blue:0.12 alpha:menuOpacity];
}

- (void)updateTitleGlow {
    if (rgbGlowText) {
        self.titleLabel.layer.shadowColor = [UIColor cyanColor].CGColor;
        self.titleLabel.layer.shadowRadius = 8.0;
        self.titleLabel.layer.shadowOpacity = 1.0;
        self.titleLabel.layer.shadowOffset = CGSizeZero;
        CABasicAnimation *colorAnim = [CABasicAnimation animationWithKeyPath:@"shadowColor"];
        colorAnim.fromValue = (id)[UIColor cyanColor].CGColor;
        colorAnim.toValue = (id)[UIColor magentaColor].CGColor;
        colorAnim.duration = 2.0;
        colorAnim.autoreverses = YES;
        colorAnim.repeatCount = HUGE_VALF;
        [self.titleLabel.layer addAnimation:colorAnim forKey:@"rgbGlow"];
    } else {
        [self.titleLabel.layer removeAllAnimations];
        self.titleLabel.layer.shadowColor = [UIColor clearColor].CGColor;
    }
}

- (void)tabTapped:(UIButton *)sender { [self switchTab:sender.tag]; }

- (void)switchTab:(NSInteger)tab {
    self.currentTab = tab;
    for (UIButton *btn in self.tabButtons) {
        BOOL active = (btn.tag == tab);
        UIColor *c = active ? [UIColor cyanColor] : [UIColor grayColor];
        ((UILabel *)[btn viewWithTag:100]).textColor = c;
        for (CALayer *l in btn.layer.sublayers) {
            if ([l isKindOfClass:[CAShapeLayer class]]) ((CAShapeLayer*)l).strokeColor = c.CGColor;
        }
    }
    
    [UIView animateWithDuration:0.2 animations:^{
        for (UIView *sub in self.contentContainer.subviews) { sub.alpha = 0; }
    } completion:^(BOOL finished) {
        for (UIView *sub in self.contentContainer.subviews) { [sub removeFromSuperview]; }
        if (tab == 0) [self buildFunctionTab];
        else if (tab == 1) [self buildSettingsTab];
        else if (tab == 2) [self buildInfoTab];
        for (UIView *sub in self.contentContainer.subviews) { sub.alpha = 0; }
        [UIView animateWithDuration:0.2 animations:^{
            for (UIView *sub in self.contentContainer.subviews) { sub.alpha = 1; }
        }];
    }];
}

- (void)buildFunctionTab {
    CGFloat y = 10;
    [self.contentContainer addSubview:[self createCard:CGRectMake(15, y, self.view.bounds.size.width-30, 50) title:@"Infinite Revive" isOn:infiniteRevive tag:1]]; y += 60;
    [self.contentContainer addSubview:[self createCard:CGRectMake(15, y, self.view.bounds.size.width-30, 50) title:@"Instant Win" isOn:instantWin tag:2]]; y += 60;
    [self.contentContainer addSubview:[self createCard:CGRectMake(15, y, self.view.bounds.size.width-30, 50) title:@"Max Hints" isOn:maxHints tag:3]]; y += 60;
    [self.contentContainer addSubview:[self createCard:CGRectMake(15, y, self.view.bounds.size.width-30, 50) title:@"Max Coins" isOn:maxCoins tag:4]]; y += 60;
    [self.contentContainer addSubview:[self createCard:CGRectMake(15, y, self.view.bounds.size.width-30, 50) title:@"No Ads" isOn:noAds tag:5]]; y += 60;
    
    UIView *sliderCard = [self makeBaseCard:CGRectMake(15, y, self.view.bounds.size.width-30, 80)];
    UILabel *sLbl = [[UILabel alloc] initWithFrame:CGRectMake(15, 10, 200, 20)];
    sLbl.text = @"Score Multiplier";
    sLbl.textColor = [UIColor whiteColor];
    sLbl.font = [UIFont boldSystemFontOfSize:14];
    [sliderCard addSubview:sLbl];
    
    UISlider *slider = [[UISlider alloc] initWithFrame:CGRectMake(15, 40, self.view.bounds.size.width-60, 30)];
    slider.minimumValue = 1.0;
    slider.maximumValue = 9999.0;
    slider.value = scoreMultiplier;
    slider.tintColor = [UIColor cyanColor];
    [slider addTarget:self action:@selector(sliderChanged:) forControlEvents:UIControlEventValueChanged];
    [sliderCard addSubview:slider];
    [self.contentContainer addSubview:sliderCard];
}

- (void)buildSettingsTab {
    CGFloat y = 10;
    UIView *themeCard = [self makeBaseCard:CGRectMake(15, y, self.view.bounds.size.width-30, 50)];
    UILabel *tLbl = [[UILabel alloc] initWithFrame:CGRectMake(15, 0, 150, 50)];
    tLbl.text = @"Glass Theme";
    tLbl.textColor = [UIColor whiteColor];
    [themeCard addSubview:tLbl];
    UISwitch *themeSwitch = [[UISwitch alloc] initWithFrame:CGRectMake(themeCard.bounds.size.width - 65, 10, 51, 31)];
    themeSwitch.on = isGlassTheme;
    themeSwitch.onTintColor = [UIColor cyanColor];
    [themeSwitch addTarget:self action:@selector(toggleTheme:) forControlEvents:UIControlEventValueChanged];
    [themeCard addSubview:themeSwitch];
    [self.contentContainer addSubview:themeCard]; y += 60;
    
    UIView *rgbCard = [self makeBaseCard:CGRectMake(15, y, self.view.bounds.size.width-30, 50)];
    UILabel *rLbl = [[UILabel alloc] initWithFrame:CGRectMake(15, 0, 150, 50)];
    rLbl.text = @"RGB Glow Text";
    rLbl.textColor = [UIColor whiteColor];
    [rgbCard addSubview:rLbl];
    UISwitch *rgbSwitch = [[UISwitch alloc] initWithFrame:CGRectMake(rgbCard.bounds.size.width - 65, 10, 51, 31)];
    rgbSwitch.on = rgbGlowText;
    rgbSwitch.onTintColor = [UIColor cyanColor];
    [rgbSwitch addTarget:self action:@selector(toggleRGB:) forControlEvents:UIControlEventValueChanged];
    [rgbCard addSubview:rgbSwitch];
    [self.contentContainer addSubview:rgbCard]; y += 60;
    
    UIView *opacityCard = [self makeBaseCard:CGRectMake(15, y, self.view.bounds.size.width-30, 80)];
    UILabel *oLbl = [[UILabel alloc] initWithFrame:CGRectMake(15, 10, 200, 20)];
    oLbl.text = @"Menu Opacity";
    oLbl.textColor = [UIColor whiteColor];
    [opacityCard addSubview:oLbl];
    UISlider *opSlider = [[UISlider alloc] initWithFrame:CGRectMake(15, 40, self.view.bounds.size.width-60, 30)];
    opSlider.minimumValue = 0.5;
    opSlider.maximumValue = 1.0;
    opSlider.value = menuOpacity;
    opSlider.tintColor = [UIColor cyanColor];
    [opSlider addTarget:self action:@selector(opacityChanged:) forControlEvents:UIControlEventValueChanged];
    [opacityCard addSubview:opSlider];
    [self.contentContainer addSubview:opacityCard];
}

- (void)buildInfoTab {
    NSArray *info = @[
        [NSString stringWithFormat:@"iOS: %@", [[UIDevice currentDevice] systemVersion]],
        [NSString stringWithFormat:@"Device: %@", [[UIDevice currentDevice] model]],
        [NSString stringWithFormat:@"App Ver: %@", [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleShortVersionString"]],
        @"Mod Ver: 4.0.0",
        @"Author: minhtruong",
        @"Status: Undetected"
    ];
    CGFloat y = 15;
    for (NSString *text in info) {
        UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(20, y, self.view.bounds.size.width-40, 25)];
        lbl.text = text;
        lbl.textColor = [UIColor whiteColor];
        lbl.font = [UIFont fontWithName:@"Menlo" size:13] ?: [UIFont systemFontOfSize:13];
        [self.contentContainer addSubview:lbl];
        y += 30;
    }
}

- (UIView *)makeBaseCard:(CGRect)frame {
    UIView *card = [[UIView alloc] initWithFrame:frame];
    card.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.06];
    card.layer.cornerRadius = 12;
    card.layer.borderWidth = 1.0;
    card.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.1].CGColor;
    return card;
}

- (UIView *)createCard:(CGRect)frame title:(NSString *)title isOn:(BOOL)isOn tag:(NSInteger)tag {
    UIView *card = [self makeBaseCard:frame];
    UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(15, 0, 200, 50)];
    lbl.text = title;
    lbl.textColor = [UIColor whiteColor];
    lbl.font = [UIFont boldSystemFontOfSize:15];
    [card addSubview:lbl];
    UISwitch *sw = [[UISwitch alloc] initWithFrame:CGRectMake(card.bounds.size.width - 65, 10, 51, 31)];
    sw.on = isOn;
    sw.onTintColor = [UIColor cyanColor];
    sw.tag = tag;
    [sw addTarget:self action:@selector(toggleState:) forControlEvents:UIControlEventValueChanged];
    [card addSubview:sw];
    return card;
}

- (void)toggleState:(UISwitch *)sender {
    if (sender.tag == 1) infiniteRevive = sender.isOn;
    if (sender.tag == 2) instantWin = sender.isOn;
    if (sender.tag == 3) maxHints = sender.isOn;
    if (sender.tag == 4) maxCoins = sender.isOn;
    if (sender.tag == 5) noAds = sender.isOn;
    saveConfig();
}

- (void)sliderChanged:(UISlider *)sender { scoreMultiplier = sender.value; saveConfig(); }
- (void)toggleTheme:(UISwitch *)sender { isGlassTheme = sender.isOn; [self updateTheme]; saveConfig(); }
- (void)toggleRGB:(UISwitch *)sender { rgbGlowText = sender.isOn; [self updateTitleGlow]; saveConfig(); }
- (void)opacityChanged:(UISlider *)sender { menuOpacity = sender.value; [self updateTheme]; saveConfig(); }

@end

// ============================================================
// GLOBAL TOGGLE LOGIC (UIApplication Category)
// ============================================================
@interface UIApplication (MenuToggle)
- (void)toggleMenuAction;
@end

@implementation UIApplication (MenuToggle)
- (void)toggleMenuAction {
    if (menuWindow.isHidden) {
        menuWindow.hidden = NO;
        menuWindow.alpha = 0.0;
        menuWindow.transform = CGAffineTransformMakeScale(0.8, 0.8);
        
        [UIView animateWithDuration:0.4 delay:0 usingSpringWithDamping:0.7 initialSpringVelocity:0.5 options:UIViewAnimationOptionAllowUserInteraction animations:^{
            menuWindow.alpha = 1.0;
            menuWindow.transform = CGAffineTransformIdentity;
        } completion:nil];
    } else {
        [UIView animateWithDuration:0.3 animations:^{
            menuWindow.alpha = 0.0;
            menuWindow.transform = CGAffineTransformMakeScale(0.8, 0.8);
        } completion:^(BOOL finished) {
            menuWindow.hidden = YES;
            menuWindow.transform = CGAffineTransformIdentity;
        }];
    }
}
@end

// ============================================================
// AURORA TEXT & GLOBAL TAP
// ============================================================
static void showAuroraText() {
    dispatch_async(dispatch_get_main_queue(), ^{
        @try {
            static BOOL created = NO;
            if (created) return;
            created = YES;
            
            textWindow = [[UIWindow alloc] initWithFrame:CGRectMake(0, [UIScreen mainScreen].bounds.size.height - 80, [UIScreen mainScreen].bounds.size.width, 40)];
            textWindow.windowLevel = UIWindowLevelAlert + 1;
            textWindow.backgroundColor = [UIColor clearColor];
            textWindow.userInteractionEnabled = YES;
            
            UIView *tapView = [[UIView alloc] initWithFrame:textWindow.bounds];
            tapView.backgroundColor = [UIColor clearColor];
            
            UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:[UIApplication sharedApplication] action:@selector(toggleMenuAction)];
            [tapView addGestureRecognizer:tap];
            [textWindow addSubview:tapView];
            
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
                (id)[UIColor cyanColor].CGColor, (id)[UIColor purpleColor].CGColor,
                (id)[UIColor blueColor].CGColor, (id)[UIColor magentaColor].CGColor,
                (id)[UIColor greenColor].CGColor, (id)[UIColor cyanColor].CGColor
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
            
            [tapView.layer addSublayer:textLayer];
            textWindow.hidden = NO;
        } @catch (NSException *e) {}
    });
}

// ============================================================
// HOOKS & INIT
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

static void (*orig_viewDidAppear)(id, SEL, BOOL);
static void new_viewDidAppear(id self, SEL _cmd, BOOL animated) {
    orig_viewDidAppear(self, _cmd, animated);
    showAuroraText();
}

__attribute__((constructor))
static void init() {
    @try {
        loadConfig();
        
        // Setup Menu Window
        CGRect screen = [UIScreen mainScreen].bounds;
        CGFloat width = 320;
        CGFloat height = 520;
        menuWindow = [[UIWindow alloc] initWithFrame:CGRectMake((screen.size.width - width)/2, (screen.size.height - height)/2, width, height)];
        menuWindow.windowLevel = UIWindowLevelAlert + 2;
        menuWindow.backgroundColor = [UIColor clearColor];
        menuWindow.rootViewController = [[ProMenuVC alloc] init];
        menuWindow.hidden = YES;
        
        // Hooks
        Class userDefaultsClass = NSClassFromString(@"NSUserDefaults");
        if (userDefaultsClass) {
            Method m = class_getInstanceMethod(userDefaultsClass, @selector(objectForKey:));
            if (m) {
                orig_objectForKey = (void *)method_getImplementation(m);
                method_setImplementation(m, (IMP)new_objectForKey);
            }
        }
        
        Method vda = class_getInstanceMethod([UIViewController class], @selector(viewDidAppear:));
        if (vda) {
            orig_viewDidAppear = (void *)method_getImplementation(vda);
            method_setImplementation(vda, (IMP)new_viewDidAppear);
        }
        
        // Global 3-finger triple tap on main window
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(3.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                    // Tìm dòng này:
        // UIWindow *mainWin = [UIApplication sharedApplication].keyWindow;
        
        // Đổi thành dòng này:
        UIWindow *mainWin = [UIApplication sharedApplication].windows.firstObject;
            if (mainWin) {
                UITapGestureRecognizer *globalTap = [[UITapGestureRecognizer alloc] initWithTarget:[UIApplication sharedApplication] action:@selector(toggleMenuAction)];
                globalTap.numberOfTouchesRequired = 3;
                globalTap.numberOfTapsRequired = 3;
                globalTap.cancelsTouchesInView = NO;
                [mainWin addGestureRecognizer:globalTap];
            }
        });
        
        [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidEnterBackgroundNotification object:nil queue:nil usingBlock:^(NSNotification *note) { isAppActive = NO; }];
        [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationWillEnterForegroundNotification object:nil queue:nil usingBlock:^(NSNotification *note) { isAppActive = YES; }];
        
        scanMemoryForScore();
    } @catch (NSException *e) {}
}
