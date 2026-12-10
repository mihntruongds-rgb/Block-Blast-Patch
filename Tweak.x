#import <UIKit/UIKit.h>

__attribute__((constructor))
static void init() {
    dispatch_async(dispatch_get_main_queue(), ^{
        // Just a simple label, no complex UI yet
        UIWindow *window = [[UIWindow alloc] initWithFrame:CGRectMake(0, [UIScreen mainScreen].bounds.size.height - 100, [UIScreen mainScreen].bounds.size.width, 50)];
        window.windowLevel = UIWindowLevelAlert + 1;
        window.backgroundColor = [UIColor clearColor];
        window.userInteractionEnabled = NO;
        
        UILabel *label = [[UILabel alloc] initWithFrame:window.bounds];
        label.text = @"minhtruong ios";
        label.textColor = [UIColor cyanColor];
        label.font = [UIFont boldSystemFontOfSize:24];
        label.textAlignment = NSTextAlignmentCenter;
        
        [window addSubview:label];
        window.hidden = NO;
    });
}
