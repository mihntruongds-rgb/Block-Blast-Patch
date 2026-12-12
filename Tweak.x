#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>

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

static UIWindow *textWindow = nil;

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
// MENU VIEW (No Blur, Just UIView)
// ============================================================
@interface ProMenuView : UIView
@property (nonatomic, strong) UIView *contentContainer;
@property (nonatomic, strong) UIView *solidBg;
@property (nonatomic, strong) NSMutableArray *tabButtons;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, assign) NSInteger currentTab;
@end

@implementation ProMenuView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.currentTab = 0;
        [self setupUI];
    }
    return self;
}

- (void)setupUI {
    self.solidBg = [[UIView alloc] initWithFrame:self.bounds];
    self.solidBg.backgroundColor = [UIColor colorWithRed:0.1 green:0.1 blue:0.15 alpha:0.95];
    self.solidBg.layer.cornerRadius = 20;
    self.solidBg.clipsToBounds = YES;
    self.solidBg.layer.borderWidth = 1.0;
    self.solidBg.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.2].CGColor;
    [self addSubview:self.solidBg];
    
    UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.bounds.size.width, 130)];
    header.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.05];
    
    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePan:)];
    [header addGestureRecognizer:pan];
    
    self.titleLabel = [[UILabel alloc] initWithFrame:CGRectMake(0, 15, self.bounds.size.width, 30)];
    self.titleLabel.text = @"minhtruong ios";
    self.titleLabel.textColor = [UIColor whiteColor];
    self.titleLabel.font = [UIFont fontWithName:@"SFProRounded-Heavy" size:22] ?: [UIFont boldSystemFontOfSize:22];
    self.titleLabel.textAlignment = NSTextAlignmentCenter;
    [self updateTitleGlow];
    [header addSubview:self.titleLabel];
    
    self.tabButtons = [NSMutableArray array];
    CGFloat tabWidth = self.bounds.size.width / 3.0;
    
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
    
    [self addSubview:header];
    
    self.contentContainer = [[UIView alloc] initWithFrame:CGRectMake(0, 130, self.bounds.size.width, self.bounds.size.height - 130)];
    [self addSubview:self.contentContainer];
    
    [self switchTab:0];
}

- (void)handlePan:(UIPanGestureRecognizer *)pan {
    CGPoint translation = [pan translationInView:self.superview];
    self.center = CGPointMake(self.center.x + translation.x, self.center.y + translation.y);
    [pan setTranslation:CGPointZero inView:self.superview];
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
    
    for (UIView *sub in self.contentContainer.subviews) { [sub removeFromSuperview]; }
    if (tab == 0) [self buildFunctionTab];
    else if (tab == 1) [self buildSettingsTab];
    else if (tab == 2) [self buildInfoTab];
}

- (void)buildFunctionTab {
    CGFloat y = 10;
    [self.contentContainer addSubview:[self createCard:CGRectMake(15, y, self.bounds.size.width-30, 50) title:@"Infinite Revive" isOn:infiniteRevive tag:1]]; y += 60;
    [self.contentContainer addSubview:[self createCard:CGRectMake(15, y, self.bounds.size.width-30, 50) title:@"Instant Win" isOn:instantWin tag:2]]; y += 60;
    [self.contentContainer addSubview:[self createCard:CGRectMake(15, y, self.bounds.size.width-30, 50) title:@"Max Hints" isOn:maxHints tag:3]]; y += 60;
    [self.contentContainer addSubview:[self createCard:CGRectMake(15, y, self.bounds.size.width-30, 50) title:@"Max Coins" isOn:maxCoins tag:4]]; y += 60;
    [self.contentContainer addSubview:[self createCard:CGRectMake(15, y, self.bounds.size.width-30, 50) title:@"No Ads" isOn:noAds tag:5]]; y += 60;
    
    UIView *sliderCard = [self makeBaseCard:CGRectMake(15, y, self.bounds.size.width-30, 80)];
    UILabel *sLbl = [[UILabel alloc] initWithFrame:CGRectMake(15, 10, 200, 20)];
    sLbl.text = @"Score Multiplier";
    sLbl.textColor = [UIColor whiteColor];
    sLbl.font = [UIFont boldSystemFontOfSize:14];
    [sliderCard addSubview:sLbl];
    
    UISlider *slider = [[UISlider alloc] initWithFrame:CGRectMake(15, 40, self.bounds.size.width-60, 30)];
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
    UIView *themeCard = [self makeBaseCard:CGRectMake(15, y, self.bounds.size.width-30, 50)];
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
    
    UIView *rgbCard = [self makeBaseCard:CGRectMake(15, y, self.bounds.size.width-30, 50)];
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
    
    UIView *opacityCard = [self makeBaseCard:CGRectMake(15, y, self.bounds.size.width-30, 80)];
    UILabel *oLbl = [[UILabel alloc] initWithFrame:CGRectMake(15, 10, 200, 20)];
    oLbl.text = @"Menu Opacity";
    oLbl.textColor = [UIColor whiteColor];
    [opacityCard addSubview:oLbl];
    UISlider *opSlider = [[UISlider alloc] initWithFrame:CGRectMake(15, 40, self.bounds.size.width-60, 30)];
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
        @"Author: minhtruong"
    ];
    CGFloat y = 15;
    for (NSString *text in info) {
        UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(20, y, self.bounds.size.width-40, 25)];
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
- (void)toggleTheme:(UISwitch *)sender { isGlassTheme = sender.isOn; saveConfig(); }
- (void)toggleRGB:(UISwitch *)sender { rgbGlowText = sender.isOn; [self updateTitleGlow]; saveConfig(); }
- (void)opacityChanged:(UISlider *)sender { menuOpacity = sender.value; saveConfig(); }

@end

// ============================================================
// AURORA TEXT & TOGGLE LOGIC
// ============================================================
@interface UIApplication (MenuToggle)
- (void)toggleMenuAction;
@end

@implementation UIApplication (MenuToggle)
- (void)toggleMenuAction {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIWindow *win = [UIApplication sharedApplication].windows.firstObject;
        if (!win) return;
        
        ProMenuView *existing = (ProMenuView *)[win viewWithTag:9999];
        if (existing) {
            [existing removeFromSuperview];
        } else {
            ProMenuView *menu = [[ProMenuView alloc] initWithFrame:CGRectMake((win.bounds.size.width - 320)/2, (win.bounds.size.height - 520)/2, 320, 520)];
            menu.tag = 9999;
            [win addSubview:menu];
        }
    });
}
@end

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

static void (*orig_viewDidAppear)(id, SEL, BOOL);
static void new_viewDidAppear(id self, SEL _cmd, BOOL animated) {
    orig_viewDidAppear(self, _cmd, animated);
    showAuroraText();
}

__attribute__((constructor))
static void init() {
    @try {
        loadConfig();
        Method vda = class_getInstanceMethod([UIViewController class], @selector(viewDidAppear:));
        if (vda) {
            orig_viewDidAppear = (void *)method_getImplementation(vda);
            method_setImplementation(vda, (IMP)new_viewDidAppear);
        }
    } @catch (NSException *e) {}
}
