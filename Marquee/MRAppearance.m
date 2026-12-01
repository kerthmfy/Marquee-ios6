//
//  MRAppearance.m
//  Marquee
//
//  The drawing behaviour follows Matinee's MTAppearance: iOS 6 store chrome,
//  a brushed charcoal tab bar, and bordered charcoal cards on pinstripe paper.
//

#import "MRAppearance.h"
#import "MRLayout.h"
#import "MRTabBarChromeView.h"

#import <math.h>
#import <QuartzCore/QuartzCore.h>

static const CGFloat MRTabBarHeight = 49.0;
static const CGFloat MRNavigationBarHeight = 44.0;
static const CGFloat MRSideInset = 8.0;
static const CGFloat MRTabIconSide = 30.0;

static const NSInteger MRCardBackgroundTag = 0x4D524344; // 'MRCD'

static UIColor *MRColor(CGFloat red, CGFloat green, CGFloat blue)
{
    return [UIColor colorWithRed:red / 255.0 green:green / 255.0 blue:blue / 255.0 alpha:1.0];
}

static void MRDrawGradientGlyph(CGContextRef ctx, UIBezierPath *path, BOOL stroked,
                                CGFloat lineWidth, NSArray *colors, CGFloat height)
{
    CGContextSaveGState(ctx);
    if (stroked) {
        CGContextSetLineWidth(ctx, lineWidth);
        CGContextSetLineCap(ctx, kCGLineCapRound);
        CGContextSetLineJoin(ctx, kCGLineJoinRound);
        CGContextAddPath(ctx, path.CGPath);
        CGContextReplacePathWithStrokedPath(ctx);
        CGContextClip(ctx);
    } else {
        [path addClip];
    }

    NSMutableArray *cgColors = [NSMutableArray arrayWithCapacity:colors.count];
    for (UIColor *color in colors) {
        [cgColors addObject:(__bridge id)color.CGColor];
    }
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGGradientRef gradient = CGGradientCreateWithColors(space,
                                                        (__bridge CFArrayRef)cgColors,
                                                        NULL);
    CGContextDrawLinearGradient(ctx, gradient,
                                CGPointMake(0.0, 0.0),
                                CGPointMake(0.0, height),
                                0);
    CGGradientRelease(gradient);
    CGColorSpaceRelease(space);
    CGContextRestoreGState(ctx);
}

static UIBezierPath *MRStarPath(CGFloat centerX, CGFloat centerY,
                                CGFloat outerRadius, CGFloat innerRadius)
{
    UIBezierPath *path = [UIBezierPath bezierPath];
    for (NSInteger i = 0; i < 10; i++) {
        CGFloat angle = -M_PI_2 + (CGFloat)i * M_PI / 5.0;
        CGFloat radius = (i % 2 == 0) ? outerRadius : innerRadius;
        CGPoint point = CGPointMake(centerX + cos(angle) * radius,
                                    centerY + sin(angle) * radius);
        if (i == 0) {
            [path moveToPoint:point];
        } else {
            [path addLineToPoint:point];
        }
    }
    [path closePath];
    return path;
}

static UIImage *MRBarButtonImage(CGFloat width, BOOL back, BOOL highlighted)
{
    CGSize size = CGSizeMake(width, 30.0);
    UIGraphicsBeginImageContextWithOptions(size, NO, 0.0);
    CGContextRef ctx = UIGraphicsGetCurrentContext();

    UIBezierPath *path = nil;
    if (back) {
        path = [UIBezierPath bezierPath];
        [path moveToPoint:CGPointMake(8.5, 0.5)];
        [path addLineToPoint:CGPointMake(width - 0.5, 0.5)];
        [path addLineToPoint:CGPointMake(width - 0.5, 29.5)];
        [path addLineToPoint:CGPointMake(8.5, 29.5)];
        [path addLineToPoint:CGPointMake(0.5, 15.0)];
        [path closePath];
    } else {
        path = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(0.5, 0.5, width - 1.0, 29.0)
                                          cornerRadius:5.0];
    }

    CGContextSaveGState(ctx);
    [path addClip];

    NSArray *colors = highlighted
        ? @[
            (__bridge id)MRColor(101, 101, 108).CGColor,
            (__bridge id)MRColor(66, 66, 72).CGColor
          ]
        : @[
            (__bridge id)MRColor(94, 94, 101).CGColor,
            (__bridge id)MRColor(66, 66, 72).CGColor,
            (__bridge id)MRColor(50, 50, 56).CGColor
          ];
    CGFloat normalLocations[] = { 0.0, 0.52, 1.0 };
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGGradientRef gradient = CGGradientCreateWithColors(space,
                                                        (__bridge CFArrayRef)colors,
                                                        highlighted ? NULL : normalLocations);
    CGContextDrawLinearGradient(ctx, gradient,
                                CGPointMake(0.0, 0.0),
                                CGPointMake(0.0, 30.0),
                                0);
    CGGradientRelease(gradient);
    CGColorSpaceRelease(space);

    CGContextSetFillColorWithColor(ctx,
        [UIColor colorWithWhite:1.0 alpha:0.10].CGColor);
    CGContextFillRect(ctx, CGRectMake(3.0, 1.5, width - 6.0, 1.0));
    CGContextRestoreGState(ctx);

    CGContextSetStrokeColorWithColor(ctx, MRColor(22, 22, 25).CGColor);
    CGContextSetLineWidth(ctx, 1.0);
    CGContextAddPath(ctx, path.CGPath);
    CGContextStrokePath(ctx);

    UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return image;
}

static UIImage *MRSegmentImage(BOOL selected, BOOL highlighted)
{
    CGFloat height = 29.0;
    CGSize size = CGSizeMake(12.0, height);
    UIGraphicsBeginImageContextWithOptions(size, YES, 0.0);
    CGContextRef ctx = UIGraphicsGetCurrentContext();

    NSArray *colors = nil;
    if (selected) {
        colors = @[
            (__bridge id)MRColor(108, 108, 116).CGColor,
            (__bridge id)MRColor(79, 79, 86).CGColor,
            (__bridge id)MRColor(62, 62, 68).CGColor
        ];
    } else if (highlighted) {
        colors = @[
            (__bridge id)MRColor(80, 80, 87).CGColor,
            (__bridge id)MRColor(58, 58, 64).CGColor
        ];
    } else {
        colors = @[
            (__bridge id)MRColor(56, 56, 62).CGColor,
            (__bridge id)MRColor(43, 43, 48).CGColor
        ];
    }
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGGradientRef gradient = CGGradientCreateWithColors(space,
                                                        (__bridge CFArrayRef)colors,
                                                        NULL);
    CGContextDrawLinearGradient(ctx, gradient,
                                CGPointMake(0.0, 0.0),
                                CGPointMake(0.0, height),
                                0);
    CGGradientRelease(gradient);
    CGColorSpaceRelease(space);

    [[UIColor colorWithWhite:0.0 alpha:0.45] setFill];
    CGContextFillRect(ctx, CGRectMake(0.0, height - 1.0, 12.0, 1.0));

    UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return [image resizableImageWithCapInsets:UIEdgeInsetsMake(4.0, 5.0, 4.0, 5.0)];
}

static UIImage *MRSegmentDividerImage(void)
{
    UIGraphicsBeginImageContextWithOptions(CGSizeMake(1.0, 29.0), YES, 0.0);
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    [[UIColor colorWithWhite:0.0 alpha:0.55] setFill];
    CGContextFillRect(ctx, CGRectMake(0.0, 0.0, 1.0, 29.0));
    UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return image;
}

static UIImage *MRSearchFieldImage(void)
{
    CGSize size = CGSizeMake(24.0, 30.0);
    UIGraphicsBeginImageContextWithOptions(size, NO, 0.0);
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    CGRect rect = CGRectMake(0.5, 0.5, 23.0, 29.0);
    UIBezierPath *path = [UIBezierPath bezierPathWithRoundedRect:rect cornerRadius:15.0];

    CGContextSaveGState(ctx);
    [path addClip];
    [[MRAppearance raisedFillColor] setFill];
    CGContextFillRect(ctx, rect);
    CGContextRestoreGState(ctx);

    [[UIColor colorWithWhite:0.0 alpha:0.55] setStroke];
    path.lineWidth = 1.0;
    [path stroke];

    UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return [image resizableImageWithCapInsets:UIEdgeInsetsMake(14.0, 14.0, 14.0, 14.0)];
}

#pragma mark - Card background

@interface MRCardBackgroundView : UIView
@property (nonatomic, assign) BOOL first;
@property (nonatomic, assign) BOOL last;
@end

static UIBezierPath *MRCardShapePath(CGRect rect, BOOL first, BOOL last)
{
    CGFloat radius = 9.0;

    if (first && last) {
        return [UIBezierPath bezierPathWithRoundedRect:rect cornerRadius:radius];
    }

    UIBezierPath *path = [UIBezierPath bezierPath];
    if (first) {
        [path moveToPoint:CGPointMake(CGRectGetMinX(rect), CGRectGetMaxY(rect))];
        [path addLineToPoint:CGPointMake(CGRectGetMinX(rect), CGRectGetMinY(rect) + radius)];
        [path addArcWithCenter:CGPointMake(CGRectGetMinX(rect) + radius, CGRectGetMinY(rect) + radius)
                        radius:radius
                    startAngle:M_PI
                      endAngle:1.5 * M_PI
                     clockwise:YES];
        [path addLineToPoint:CGPointMake(CGRectGetMaxX(rect) - radius, CGRectGetMinY(rect))];
        [path addArcWithCenter:CGPointMake(CGRectGetMaxX(rect) - radius, CGRectGetMinY(rect) + radius)
                        radius:radius
                    startAngle:1.5 * M_PI
                      endAngle:0.0
                     clockwise:YES];
        [path addLineToPoint:CGPointMake(CGRectGetMaxX(rect), CGRectGetMaxY(rect))];
        [path closePath];
    } else if (last) {
        [path moveToPoint:CGPointMake(CGRectGetMinX(rect), CGRectGetMinY(rect))];
        [path addLineToPoint:CGPointMake(CGRectGetMinX(rect), CGRectGetMaxY(rect) - radius)];
        [path addArcWithCenter:CGPointMake(CGRectGetMinX(rect) + radius, CGRectGetMaxY(rect) - radius)
                        radius:radius
                    startAngle:M_PI
                      endAngle:0.5 * M_PI
                     clockwise:NO];
        [path addLineToPoint:CGPointMake(CGRectGetMaxX(rect) - radius, CGRectGetMaxY(rect))];
        [path addArcWithCenter:CGPointMake(CGRectGetMaxX(rect) - radius, CGRectGetMaxY(rect) - radius)
                        radius:radius
                    startAngle:0.5 * M_PI
                      endAngle:0.0
                     clockwise:NO];
        [path addLineToPoint:CGPointMake(CGRectGetMaxX(rect), CGRectGetMinY(rect))];
        [path closePath];
    } else {
        path = [UIBezierPath bezierPathWithRect:rect];
    }
    return path;
}

static UIBezierPath *MRCardOutlinePath(CGRect rect, BOOL first, BOOL last)
{
    CGFloat radius = 9.0;

    if (first && last) {
        return [UIBezierPath bezierPathWithRoundedRect:rect cornerRadius:radius];
    }

    UIBezierPath *path = [UIBezierPath bezierPath];
    if (first) {
        [path moveToPoint:CGPointMake(CGRectGetMinX(rect), CGRectGetMaxY(rect))];
        [path addLineToPoint:CGPointMake(CGRectGetMinX(rect), CGRectGetMinY(rect) + radius)];
        [path addArcWithCenter:CGPointMake(CGRectGetMinX(rect) + radius, CGRectGetMinY(rect) + radius)
                        radius:radius
                    startAngle:M_PI
                      endAngle:1.5 * M_PI
                     clockwise:YES];
        [path addLineToPoint:CGPointMake(CGRectGetMaxX(rect) - radius, CGRectGetMinY(rect))];
        [path addArcWithCenter:CGPointMake(CGRectGetMaxX(rect) - radius, CGRectGetMinY(rect) + radius)
                        radius:radius
                    startAngle:1.5 * M_PI
                      endAngle:0.0
                     clockwise:YES];
        [path addLineToPoint:CGPointMake(CGRectGetMaxX(rect), CGRectGetMaxY(rect))];
    } else if (last) {
        [path moveToPoint:CGPointMake(CGRectGetMinX(rect), CGRectGetMinY(rect))];
        [path addLineToPoint:CGPointMake(CGRectGetMinX(rect), CGRectGetMaxY(rect) - radius)];
        [path addArcWithCenter:CGPointMake(CGRectGetMinX(rect) + radius, CGRectGetMaxY(rect) - radius)
                        radius:radius
                    startAngle:M_PI
                      endAngle:0.5 * M_PI
                     clockwise:NO];
        [path addLineToPoint:CGPointMake(CGRectGetMaxX(rect) - radius, CGRectGetMaxY(rect))];
        [path addArcWithCenter:CGPointMake(CGRectGetMaxX(rect) - radius, CGRectGetMaxY(rect) - radius)
                        radius:radius
                    startAngle:0.5 * M_PI
                      endAngle:0.0
                     clockwise:NO];
        [path addLineToPoint:CGPointMake(CGRectGetMaxX(rect), CGRectGetMinY(rect))];
    } else {
        [path moveToPoint:CGPointMake(CGRectGetMinX(rect), CGRectGetMinY(rect))];
        [path addLineToPoint:CGPointMake(CGRectGetMinX(rect), CGRectGetMaxY(rect))];
        [path moveToPoint:CGPointMake(CGRectGetMaxX(rect), CGRectGetMinY(rect))];
        [path addLineToPoint:CGPointMake(CGRectGetMaxX(rect), CGRectGetMaxY(rect))];
    }
    return path;
}

@implementation MRCardBackgroundView

- (id)initWithFrame:(CGRect)frame
{
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.opaque = NO;
        self.userInteractionEnabled = NO;
        self.contentMode = UIViewContentModeRedraw;
        self.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    }
    return self;
}

- (void)setFirst:(BOOL)first
{
    _first = first;
    [self setNeedsDisplay];
}

- (void)setLast:(BOOL)last
{
    _last = last;
    [self setNeedsDisplay];
}

- (void)drawRect:(CGRect)rect
{
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    if (!ctx) {
        return;
    }

    CGRect card = CGRectMake(MRSideInset, 0.0,
                             CGRectGetWidth(self.bounds) - MRSideInset * 2.0,
                             CGRectGetHeight(self.bounds));
    CGFloat scale = self.contentScaleFactor;
    if (scale <= 0.0) {
        scale = 1.0;
    }
    CGFloat hairline = 1.0 / scale;

    UIBezierPath *shape = MRCardShapePath(card, self.first, self.last);
    CGContextSaveGState(ctx);
    [shape addClip];
    [[MRAppearance cardFillColor] setFill];
    CGContextFillRect(ctx, card);
    CGContextRestoreGState(ctx);

    UIBezierPath *outline = MRCardOutlinePath(card, self.first, self.last);
    [[MRAppearance sep] setStroke];
    outline.lineWidth = hairline;
    [outline stroke];

    if (!self.last) {
        CGContextSetFillColorWithColor(ctx, [[MRAppearance sep] CGColor]);
        CGContextFillRect(ctx, CGRectMake(CGRectGetMinX(card),
                                          CGRectGetMaxY(self.bounds) - hairline,
                                          CGRectGetWidth(card),
                                          hairline));
    }

}

@end

#pragma mark - Section head

@interface MRSectionHeaderView : UIView
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, assign) BOOL pinstripe;
- (id)initWithTitle:(NSString *)title pinstripe:(BOOL)pinstripe;
@end

@implementation MRSectionHeaderView

- (id)initWithTitle:(NSString *)title pinstripe:(BOOL)pinstripe
{
    MRDeviceClass device =
        [MRLayout deviceClassForIdiom:[[UIDevice currentDevice] userInterfaceIdiom]];
    self = [super initWithFrame:CGRectMake(0.0, 0.0,
        [MRLayout contentMaxWidthForDeviceClass:device], 32.0)];
    if (self) {
        self.autoresizingMask = UIViewAutoresizingFlexibleWidth;
        _pinstripe = pinstripe;
        self.backgroundColor = [MRAppearance chromeBarColor];
        self.opaque = YES;

        _titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _titleLabel.backgroundColor = [UIColor clearColor];
        _titleLabel.text = title != nil ? title : @"";
        _titleLabel.font = [MRAppearance rowHeaderFont];
        _titleLabel.textColor = [UIColor whiteColor];
        _titleLabel.shadowColor = [UIColor colorWithWhite:0.0 alpha:0.65];
        _titleLabel.shadowOffset = CGSizeMake(0.0, -1.0);
        [self addSubview:_titleLabel];
    }
    return self;
}

- (void)layoutSubviews
{
    [super layoutSubviews];
    MRDeviceClass device =
        [MRLayout deviceClassForIdiom:[[UIDevice currentDevice] userInterfaceIdiom]];
    CGFloat width = CGRectGetWidth(self.bounds);
    // The bar itself spans the whole screen, but the cards it labels sit in a
    // centred column. Line the title up with the cards' left edge instead of
    // leaving it stranded at the screen edge. On iPhone the bar is the column,
    // so the shipped inset is kept untouched.
    CGFloat columnInset = [MRLayout contentColumnInsetForWidth:width deviceClass:device];
    CGFloat inset = columnInset > 0.0
        ? columnInset + MRSideInset
        : [MRLayout rowSideInsetForDeviceClass:device];
    self.titleLabel.frame = CGRectMake(inset, 9.0, width - inset * 2.0, 17.0);
}

- (void)drawRect:(CGRect)rect
{
    CGFloat scale = self.contentScaleFactor;
    if (scale <= 0.0) {
        scale = 1.0;
    }
    CGFloat hairline = 1.0 / scale;
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    CGFloat width = CGRectGetWidth(self.bounds);
    CGFloat height = CGRectGetHeight(self.bounds);

    NSMutableArray *colors = [NSMutableArray array];
    [colors addObject:(__bridge id)MRColor(56, 56, 61).CGColor];
    [colors addObject:(__bridge id)MRColor(44, 44, 48).CGColor];
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGGradientRef gradient = CGGradientCreateWithColors(space,
                                                        (__bridge CFArrayRef)colors,
                                                        NULL);
    CGContextDrawLinearGradient(ctx, gradient,
                                CGPointMake(0.0, 0.0),
                                CGPointMake(0.0, height),
                                0);
    CGGradientRelease(gradient);
    CGColorSpaceRelease(space);

    if (self.pinstripe) {
        [[UIColor colorWithWhite:1.0 alpha:0.025] setFill];
        for (CGFloat x = 0.0; x < width; x += 4.0) {
            CGContextFillRect(ctx, CGRectMake(x, 0.0, 1.0, height));
        }
    }

    [[UIColor colorWithWhite:0.0 alpha:0.70] setFill];
    CGContextFillRect(ctx, CGRectMake(0.0, height - hairline, width, hairline));
}

@end

#pragma mark - Appearance

@interface MRAppearance ()
+ (UIImage *)backgroundImage;
@end

@implementation MRAppearance

+ (UIColor *)paper           { return MRColor(28, 28, 31); }
+ (UIColor *)groupBackground { return [UIColor colorWithPatternImage:[self backgroundImage]]; }
+ (UIColor *)sep             { return MRColor(44, 44, 49); }
+ (UIColor *)ink             { return MRColor(242, 242, 245); }
+ (UIColor *)muted           { return MRColor(157, 157, 165); }
+ (UIColor *)placeholder     { return MRColor(43, 43, 48); }
+ (UIColor *)link            { return MRColor(114, 169, 255); }
+ (UIColor *)navigationTint  { return MRColor(114, 169, 255); }
+ (UIColor *)green           { return MRColor(127, 214, 150); }
+ (UIColor *)starEmpty       { return MRColor(96, 96, 104); }
+ (UIColor *)starColor       { return MRColor(240, 201, 74); }
+ (UIColor *)cardFillColor   { return MRColor(35, 35, 39); }
+ (UIColor *)raisedFillColor { return MRColor(51, 51, 56); }
+ (UIColor *)chromeBarColor  { return MRColor(39, 39, 43); }
+ (UIColor *)avatarColor     { return MRColor(74, 92, 108); }
+ (UIColor *)actionTitleColor { return MRColor(58, 44, 8); }

+ (UIColor *)watchingColor   { return MRColor(114, 169, 255); }
+ (UIColor *)planColor       { return MRColor(160, 160, 168); }
+ (UIColor *)completedColor  { return MRColor(127, 214, 150); }
+ (UIColor *)holdColor       { return MRColor(230, 182, 76); }
+ (UIColor *)droppedColor    { return MRColor(255, 125, 114); }
+ (UIColor *)bannerNeutralColor { return MRColor(58, 58, 64); }
+ (UIColor *)bannerPendingColor { return MRColor(52, 82, 111); }
+ (UIColor *)bannerWarningColor { return MRColor(138, 101, 24); }
+ (UIColor *)bannerErrorColor   { return MRColor(138, 47, 42); }
+ (UIColor *)toastColor         { return MRColor(43, 43, 48); }
+ (UIColor *)progressTrackColor { return [UIColor colorWithWhite:0.0 alpha:0.72]; }
+ (UIColor *)progressFillColor  { return MRColor(114, 169, 255); }

+ (UIColor *)statusColorForWatchStatus:(MRWatchStatus)status
{
    switch (status) {
        case MRWatchStatusWatching:    return [self watchingColor];
        case MRWatchStatusPlanToWatch: return [self planColor];
        case MRWatchStatusCompleted:   return [self completedColor];
        case MRWatchStatusHold:        return [self holdColor];
        case MRWatchStatusDropped:     return [self droppedColor];
        case MRWatchStatusNone:
        default:                       return [self muted];
    }
}

+ (UIFont *)titleFont           { return [UIFont boldSystemFontOfSize:16.0]; }
+ (UIFont *)bodyFont            { return [UIFont systemFontOfSize:13.0]; }
+ (UIFont *)smallFont           { return [UIFont systemFontOfSize:11.0]; }
+ (UIFont *)groupTitleFont      { return [UIFont boldSystemFontOfSize:11.0]; }
+ (UIFont *)rowHeaderFont       { return [UIFont boldSystemFontOfSize:13.0]; }
+ (UIFont *)cardTitleFont       { return [UIFont boldSystemFontOfSize:14.0]; }
+ (UIFont *)chipFont            { return [UIFont boldSystemFontOfSize:11.0]; }
+ (UIFont *)pillFont            { return [UIFont boldSystemFontOfSize:9.0]; }
+ (UIFont *)navigationTitleFont { return [UIFont boldSystemFontOfSize:17.0]; }
+ (UIFont *)tabTitleFont        { return [UIFont boldSystemFontOfSize:10.0]; }

+ (UIImage *)navigationBarImage
{
    static UIImage *image = nil;
    if (!image) {
        CGSize size = CGSizeMake(1.0, MRNavigationBarHeight);
        UIGraphicsBeginImageContextWithOptions(size, YES, 0.0);
        CGContextRef ctx = UIGraphicsGetCurrentContext();

        NSArray *colors = @[
            (__bridge id)MRColor(58, 58, 63).CGColor,
            (__bridge id)MRColor(47, 47, 52).CGColor,
            (__bridge id)MRColor(35, 35, 39).CGColor
        ];
        CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
        CGGradientRef gradient = CGGradientCreateWithColors(space,
                                                            (__bridge CFArrayRef)colors,
                                                            NULL);
        CGContextDrawLinearGradient(ctx, gradient,
                                    CGPointMake(0.0, 0.0),
                                    CGPointMake(0.0, MRNavigationBarHeight),
                                    0);
        CGGradientRelease(gradient);
        CGColorSpaceRelease(space);

        // Dark edges only: the bar should read as one charcoal slab instead of
        // picking up a light rim under the status bar and above the content.
        [[UIColor colorWithWhite:0.0 alpha:0.92] setFill];
        CGContextFillRect(ctx, CGRectMake(0.0, 0.0, 1.0, 1.0));
        [[UIColor colorWithWhite:0.0 alpha:0.88] setFill];
        CGContextFillRect(ctx, CGRectMake(0.0, MRNavigationBarHeight - 1.0, 1.0, 1.0));

        image = UIGraphicsGetImageFromCurrentImageContext();
        UIGraphicsEndImageContext();
    }
    return image;
}

+ (UIImage *)tabBarImageForWidth:(CGFloat)width
{
    if (width <= 0.0) {
        return nil;
    }

    CGSize size = CGSizeMake(width, MRTabBarHeight);
    UIGraphicsBeginImageContextWithOptions(size, YES, 0.0);
    CGContextRef ctx = UIGraphicsGetCurrentContext();

    // Kept close to the canvas at the top: the old 56-grey start read as a
    // light band sitting above the tab icons.
    NSArray *colors = @[
        (__bridge id)MRColor(43, 43, 48).CGColor,
        (__bridge id)MRColor(28, 28, 32).CGColor,
        (__bridge id)MRColor(15, 15, 17).CGColor
    ];
    CGFloat locations[] = { 0.0, 0.55, 1.0 };
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGGradientRef gradient = CGGradientCreateWithColors(space,
                                                        (__bridge CFArrayRef)colors,
                                                        locations);
    CGContextDrawLinearGradient(ctx, gradient,
                                CGPointMake(0.0, 0.0),
                                CGPointMake(0.0, MRTabBarHeight),
                                0);
    CGGradientRelease(gradient);
    CGColorSpaceRelease(space);

    // iOS 6 store bars had a hard dark top edge. No inner highlight: on the
    // dark canvas it read as a stray light band above the tab bar.
    [[UIColor colorWithWhite:0.0 alpha:0.88] setFill];
    CGContextFillRect(ctx, CGRectMake(0.0, 0.0, width, 1.0));

    // Faint brushed-metal columns keep the bar from reading as flat black.
    for (NSUInteger x = 0; x < (NSUInteger)width; x += 2) {
        CGFloat alpha = (x % 4 == 0) ? 0.020 : 0.010;
        [[UIColor colorWithWhite:1.0 alpha:alpha] setFill];
        CGContextFillRect(ctx, CGRectMake((CGFloat)x, 2.0, 1.0,
                                          MRTabBarHeight - 2.0));
    }

    UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return image;
}

+ (UIImage *)tabSelectionImageForWidth:(CGFloat)width itemCount:(NSInteger)count
{
    // The iOS 6 Music bar lifts the selected item with a lighter charcoal
    // panel. Its width follows the current bar width and item count.
    CGFloat selectionWidth =
        [MRLayout tabBarSelectionWidthForWidth:width itemCount:count];
    if (selectionWidth <= 0.0) {
        return nil;
    }

    CGSize size = CGSizeMake(selectionWidth, MRTabBarHeight);
    UIGraphicsBeginImageContextWithOptions(size, YES, 0.0);
    CGContextRef ctx = UIGraphicsGetCurrentContext();

    NSArray *colors = @[
        (__bridge id)MRColor(87, 87, 94).CGColor,
        (__bridge id)MRColor(55, 55, 61).CGColor,
        (__bridge id)MRColor(38, 38, 43).CGColor
    ];
    CGFloat locations[] = { 0.0, 0.55, 1.0 };
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGGradientRef gradient = CGGradientCreateWithColors(space,
                                                        (__bridge CFArrayRef)colors,
                                                        locations);
    CGContextDrawLinearGradient(ctx, gradient,
                                CGPointMake(0.0, 0.0),
                                CGPointMake(0.0, MRTabBarHeight),
                                0);
    CGGradientRelease(gradient);
    CGColorSpaceRelease(space);

    [[UIColor colorWithWhite:0.0 alpha:0.78] setFill];
    CGContextFillRect(ctx, CGRectMake(0.0, 0.0, selectionWidth, 1.0));
    [[UIColor colorWithWhite:0.0 alpha:0.55] setFill];
    CGContextFillRect(ctx, CGRectMake(0.0, MRTabBarHeight - 1.0, selectionWidth, 1.0));
    [[UIColor colorWithWhite:0.0 alpha:0.72] setFill];
    CGContextFillRect(ctx, CGRectMake(0.0, 0.0, 1.0, MRTabBarHeight));
    CGContextFillRect(ctx, CGRectMake(selectionWidth - 1.0, 0.0, 1.0, MRTabBarHeight));

    UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return image;
}

+ (UIImage *)backgroundImage
{
    static UIImage *image = nil;
    if (!image) {
        UIGraphicsBeginImageContextWithOptions(CGSizeMake(4.0, 1.0), YES, 1.0);
        CGContextRef ctx = UIGraphicsGetCurrentContext();
        [MRColor(23, 23, 26) setFill];
        CGContextFillRect(ctx, CGRectMake(0.0, 0.0, 4.0, 1.0));
        [[UIColor colorWithWhite:1.0 alpha:0.030] setFill];
        CGContextFillRect(ctx, CGRectMake(0.0, 0.0, 1.0, 1.0));
        [[UIColor colorWithWhite:1.0 alpha:0.012] setFill];
        CGContextFillRect(ctx, CGRectMake(2.0, 0.0, 1.0, 1.0));
        image = UIGraphicsGetImageFromCurrentImageContext();
        UIGraphicsEndImageContext();
    }
    return image;
}

+ (UIImage *)pinstripeImage
{
    return [self backgroundImage];
}

+ (UIImage *)tabIcon:(NSInteger)index selected:(BOOL)selected
{
    UIGraphicsBeginImageContextWithOptions(CGSizeMake(MRTabIconSide, MRTabIconSide), NO, 0.0);
    CGContextRef ctx = UIGraphicsGetCurrentContext();

    NSArray *colors = selected
        ? @[ MRColor(255, 217, 100), MRColor(211, 164, 42) ]
        : @[ MRColor(224, 224, 230), MRColor(142, 142, 150) ];

    if (index == 0) {
        UIBezierPath *star = MRStarPath(12.5, 17.0, 9.0, 3.9);
        MRDrawGradientGlyph(ctx, star, NO, 0.0, colors, MRTabIconSide);

        UIBezierPath *sparkle = MRStarPath(24.0, 6.5, 3.3, 1.0);
        MRDrawGradientGlyph(ctx, sparkle, NO, 0.0, colors, MRTabIconSide);
    } else if (index == 1) {
        UIBezierPath *backCard =
            [UIBezierPath bezierPathWithRoundedRect:CGRectMake(9.0, 4.5, 14.0, 18.0)
                                       cornerRadius:2.5];
        MRDrawGradientGlyph(ctx, backCard, YES, 1.6, colors, MRTabIconSide);

        UIBezierPath *middleCard =
            [UIBezierPath bezierPathWithRoundedRect:CGRectMake(6.5, 7.5, 14.0, 18.0)
                                       cornerRadius:2.5];
        MRDrawGradientGlyph(ctx, middleCard, YES, 1.6, colors, MRTabIconSide);

        UIBezierPath *frontCard =
            [UIBezierPath bezierPathWithRoundedRect:CGRectMake(4.0, 10.5, 14.0, 18.0)
                                       cornerRadius:2.5];
        MRDrawGradientGlyph(ctx, frontCard, NO, 0.0, colors, MRTabIconSide);
    } else if (index == 2) {
        UIBezierPath *glass =
            [UIBezierPath bezierPathWithOvalInRect:CGRectMake(5.5, 5.5, 15.0, 15.0)];
        [glass moveToPoint:CGPointMake(19.0, 19.0)];
        [glass addLineToPoint:CGPointMake(25.5, 25.5)];
        MRDrawGradientGlyph(ctx, glass, YES, 2.6, colors, MRTabIconSide);
    } else {
        UIBezierPath *person =
            [UIBezierPath bezierPathWithOvalInRect:CGRectMake(10.5, 4.0, 9.0, 9.0)];
        [person moveToPoint:CGPointMake(5.0, 26.0)];
        [person addCurveToPoint:CGPointMake(25.0, 26.0)
                controlPoint1:CGPointMake(5.4, 16.0)
                controlPoint2:CGPointMake(24.6, 16.0)];
        [person closePath];
        MRDrawGradientGlyph(ctx, person, NO, 0.0, colors, MRTabIconSide);
    }

    UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return image;
}

+ (UIImage *)actionButtonImage
{
    static UIImage *image = nil;
    if (!image) {
        UIGraphicsBeginImageContextWithOptions(CGSizeMake(24.0, 38.0), NO, 0.0);
        CGContextRef ctx = UIGraphicsGetCurrentContext();
        CGRect rect = CGRectMake(0.5, 0.5, 23.0, 37.0);
        UIBezierPath *path = [UIBezierPath bezierPathWithRoundedRect:rect cornerRadius:6.0];

        CGContextSaveGState(ctx);
        [path addClip];
        NSArray *colors = @[
            (__bridge id)MRColor(244, 213, 108).CGColor,
            (__bridge id)MRColor(223, 183, 77).CGColor,
            (__bridge id)MRColor(198, 154, 46).CGColor
        ];
        CGFloat locations[] = { 0.0, 0.52, 1.0 };
        CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
        CGGradientRef gradient = CGGradientCreateWithColors(space,
                                                            (__bridge CFArrayRef)colors,
                                                            locations);
        CGContextDrawLinearGradient(ctx, gradient,
                                    CGPointMake(0.0, 0.0),
                                    CGPointMake(0.0, 38.0),
                                    0);
        CGGradientRelease(gradient);
        CGColorSpaceRelease(space);

        [[UIColor colorWithWhite:1.0 alpha:0.42] setFill];
        CGContextFillRect(ctx, CGRectMake(3.0, 1.0, 18.0, 1.0));
        CGContextSetFillColorWithColor(ctx, MRColor(90, 68, 14).CGColor);
        CGContextFillRect(ctx, CGRectMake(3.0, 36.0, 18.0, 1.0));
        CGContextRestoreGState(ctx);

        CGContextSetStrokeColorWithColor(ctx, MRColor(128, 98, 24).CGColor);
        CGContextSetLineWidth(ctx, 1.0);
        CGContextAddPath(ctx, path.CGPath);
        CGContextStrokePath(ctx);

        image = UIGraphicsGetImageFromCurrentImageContext();
        UIGraphicsEndImageContext();
        image = [image resizableImageWithCapInsets:UIEdgeInsetsMake(8.0, 8.0, 8.0, 8.0)];
    }
    return image;
}

+ (UIImage *)dangerButtonImage
{
    static UIImage *image = nil;
    if (!image) {
        UIGraphicsBeginImageContextWithOptions(CGSizeMake(24.0, 38.0), NO, 0.0);
        CGContextRef ctx = UIGraphicsGetCurrentContext();
        CGRect rect = CGRectMake(0.5, 0.5, 23.0, 37.0);
        UIBezierPath *path = [UIBezierPath bezierPathWithRoundedRect:rect cornerRadius:6.0];

        CGContextSaveGState(ctx);
        [path addClip];
        NSArray *colors = @[
            (__bridge id)MRColor(194, 79, 69).CGColor,
            (__bridge id)MRColor(153, 48, 41).CGColor
        ];
        CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
        CGGradientRef gradient = CGGradientCreateWithColors(space,
                                                            (__bridge CFArrayRef)colors,
                                                            NULL);
        CGContextDrawLinearGradient(ctx, gradient,
                                    CGPointMake(0.0, 0.0),
                                    CGPointMake(0.0, 38.0),
                                    0);
        CGGradientRelease(gradient);
        CGColorSpaceRelease(space);
        CGContextRestoreGState(ctx);

        CGContextSetStrokeColorWithColor(ctx, MRColor(97, 26, 20).CGColor);
        CGContextSetLineWidth(ctx, 1.0);
        CGContextAddPath(ctx, path.CGPath);
        CGContextStrokePath(ctx);

        image = UIGraphicsGetImageFromCurrentImageContext();
        UIGraphicsEndImageContext();
        image = [image resizableImageWithCapInsets:UIEdgeInsetsMake(8.0, 8.0, 8.0, 8.0)];
    }
    return image;
}

+ (void)styleNavigationBar:(UINavigationBar *)bar
{
    if (!bar) {
        return;
    }

    [bar setBackgroundImage:[self navigationBarImage]
              forBarMetrics:UIBarMetricsDefault];
    bar.barStyle = UIBarStyleBlack;
    bar.translucent = NO;
    bar.tintColor = [UIColor colorWithWhite:0.32 alpha:1.0];

    NSDictionary *attributes = @{
        UITextAttributeTextColor: [UIColor whiteColor],
        UITextAttributeTextShadowColor: [UIColor colorWithWhite:0.0 alpha:0.55],
        UITextAttributeTextShadowOffset: [NSValue valueWithUIOffset:UIOffsetMake(0.0, -1.0)],
        UITextAttributeFont: [self navigationTitleFont]
    };
    [bar setTitleTextAttributes:attributes];
}

+ (void)styleTabBarItem:(UITabBarItem *)item index:(NSInteger)index
{
    if (!item) {
        return;
    }

    UIImage *normal = [self tabIcon:index selected:NO];
    UIImage *selected = [self tabIcon:index selected:YES];
    [item setFinishedSelectedImage:selected withFinishedUnselectedImage:normal];

    NSDictionary *ordinary = @{
        UITextAttributeTextColor: MRColor(190, 190, 195),
        UITextAttributeTextShadowColor: [UIColor colorWithWhite:0.0 alpha:0.80],
        UITextAttributeTextShadowOffset: [NSValue valueWithUIOffset:UIOffsetMake(0.0, -1.0)],
        UITextAttributeFont: [self tabTitleFont]
    };
    NSDictionary *active = @{
        UITextAttributeTextColor: [UIColor whiteColor],
        UITextAttributeTextShadowColor: [UIColor colorWithWhite:0.0 alpha:0.80],
        UITextAttributeTextShadowOffset: [NSValue valueWithUIOffset:UIOffsetMake(0.0, -1.0)],
        UITextAttributeFont: [self tabTitleFont]
    };
    [item setTitleTextAttributes:ordinary forState:UIControlStateNormal];
    [item setTitleTextAttributes:active forState:UIControlStateSelected];
}

+ (void)styleTabBar:(UITabBar *)tabBar
{
    if (!tabBar) {
        return;
    }

    CGFloat width = CGRectGetWidth(tabBar.bounds);
    UIImage *barImage = [self tabBarImageForWidth:width];
    if (barImage != nil) {
        [tabBar setBackgroundImage:barImage];
    }
    UIImage *selectionImage =
        [self tabSelectionImageForWidth:width itemCount:(NSInteger)tabBar.items.count];
    if (selectionImage != nil) {
        tabBar.selectionIndicatorImage = selectionImage;
    }

    NSArray *items = tabBar.items;
    for (NSUInteger i = 0; i < items.count; i++) {
        [self styleTabBarItem:[items objectAtIndex:i] index:(NSInteger)i];
    }

    MRTabBarChromeView *chrome = nil;
    for (UIView *view in tabBar.subviews) {
        if ([view isKindOfClass:[MRTabBarChromeView class]]) {
            chrome = (MRTabBarChromeView *)view;
            break;
        }
    }
    if (!chrome) {
        chrome = [[MRTabBarChromeView alloc] initWithFrame:tabBar.bounds];
        [tabBar addSubview:chrome];
    }
    chrome.frame = tabBar.bounds;
    [chrome setNeedsDisplay];
}

+ (void)styleSegmentedControl:(UISegmentedControl *)control
{
    if (!control) {
        return;
    }

    [control setBackgroundImage:MRSegmentImage(NO, NO)
                       forState:UIControlStateNormal
                    barMetrics:UIBarMetricsDefault];
    [control setBackgroundImage:MRSegmentImage(NO, YES)
                       forState:UIControlStateHighlighted
                    barMetrics:UIBarMetricsDefault];
    [control setBackgroundImage:MRSegmentImage(YES, NO)
                       forState:UIControlStateSelected
                    barMetrics:UIBarMetricsDefault];
    [control setBackgroundImage:MRSegmentImage(YES, NO)
                       forState:UIControlStateSelected | UIControlStateHighlighted
                    barMetrics:UIBarMetricsDefault];
    UIImage *divider = MRSegmentDividerImage();
    [control setDividerImage:divider
         forLeftSegmentState:UIControlStateNormal
           rightSegmentState:UIControlStateNormal
                  barMetrics:UIBarMetricsDefault];
    [control setDividerImage:divider
         forLeftSegmentState:UIControlStateSelected
           rightSegmentState:UIControlStateNormal
                  barMetrics:UIBarMetricsDefault];
    [control setDividerImage:divider
         forLeftSegmentState:UIControlStateNormal
           rightSegmentState:UIControlStateSelected
                  barMetrics:UIBarMetricsDefault];

    NSDictionary *ordinary = @{
        UITextAttributeTextColor: [UIColor colorWithWhite:0.84 alpha:1.0],
        UITextAttributeTextShadowColor: [UIColor colorWithWhite:0.0 alpha:0.55],
        UITextAttributeTextShadowOffset: [NSValue valueWithUIOffset:UIOffsetMake(0.0, -1.0)],
        UITextAttributeFont: [UIFont boldSystemFontOfSize:12.0]
    };
    NSDictionary *active = @{
        UITextAttributeTextColor: [UIColor whiteColor],
        UITextAttributeTextShadowColor: [UIColor colorWithWhite:0.0 alpha:0.55],
        UITextAttributeTextShadowOffset: [NSValue valueWithUIOffset:UIOffsetMake(0.0, -1.0)],
        UITextAttributeFont: [UIFont boldSystemFontOfSize:12.0]
    };
    [control setTitleTextAttributes:ordinary forState:UIControlStateNormal];
    [control setTitleTextAttributes:active forState:UIControlStateSelected];
    [control setTitleTextAttributes:active forState:UIControlStateHighlighted];
}

+ (void)styleSearchBar:(UISearchBar *)searchBar{
    if (!searchBar) {
        return;
    }

    [searchBar setBackgroundImage:[self navigationBarImage]];
    [searchBar setSearchFieldBackgroundImage:MRSearchFieldImage()
                                    forState:UIControlStateNormal];
    [searchBar setSearchFieldBackgroundImage:MRSearchFieldImage()
                                    forState:UIControlStateHighlighted];
    searchBar.tintColor = [UIColor colorWithWhite:0.32 alpha:1.0];
    searchBar.barStyle = UIBarStyleBlack;

    // The field is dark now, so the text and keyboard have to follow.
    for (UIView *view in searchBar.subviews) {
        if ([view isKindOfClass:[UITextField class]]) {
            UITextField *field = (UITextField *)view;
            field.textColor = [self ink];
            field.keyboardAppearance = UIKeyboardAppearanceAlert;
        }
    }
}

+ (void)styleCardView:(UIView *)view first:(BOOL)first last:(BOOL)last
{
    if (!view) {
        return;
    }

    MRCardBackgroundView *background = nil;
    for (UIView *subview in view.subviews) {
        if ([subview isKindOfClass:[MRCardBackgroundView class]]) {
            background = (MRCardBackgroundView *)subview;
            break;
        }
    }
    if (!background) {
        background = [[MRCardBackgroundView alloc] initWithFrame:view.bounds];
        background.tag = MRCardBackgroundTag;
        [view insertSubview:background atIndex:0];
    }

    background.frame = view.bounds;
    background.first = first;
    background.last = last;
    [background setNeedsDisplay];
    view.backgroundColor = [UIColor clearColor];
}

+ (void)stylePosterThumbnailView:(UIView *)view
{
    if (!view) {
        return;
    }

    view.layer.cornerRadius = 3.5;
    view.layer.masksToBounds = YES;
    view.layer.borderWidth = 0.5;
    view.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.08].CGColor;
}

+ (UIView *)sectionHeaderViewWithTitle:(NSString *)title
{
    return [[MRSectionHeaderView alloc] initWithTitle:title pinstripe:NO];
}

+ (UIView *)groupSectionHeaderViewWithTitle:(NSString *)title
{
    return [[MRSectionHeaderView alloc] initWithTitle:title pinstripe:YES];
}

+ (UIView *)sectionSpacerView
{
    UIView *view = [[UIView alloc] initWithFrame:CGRectZero];
    view.backgroundColor = [UIColor clearColor];
    view.opaque = NO;
    view.userInteractionEnabled = NO;
    return view;
}

+ (UIButton *)barButtonWithTitle:(NSString *)title
                            back:(BOOL)back
                          target:(id)target
                          action:(SEL)action
{
    UIFont *font = [UIFont boldSystemFontOfSize:12.0];
    CGSize textSize = [title sizeWithFont:font];
    CGFloat width = ceil(textSize.width) + (back ? 31.0 : 20.0);
    width = MAX(width, 44.0);
    width = MIN(width, 104.0);

    UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
    button.frame = CGRectMake(0.0, 0.0, width, 30.0);
    [button setBackgroundImage:MRBarButtonImage(width, back, NO)
                      forState:UIControlStateNormal];
    [button setBackgroundImage:MRBarButtonImage(width, back, YES)
                      forState:UIControlStateHighlighted];
    [button setTitle:title forState:UIControlStateNormal];
    button.titleLabel.font = font;
    button.titleLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    button.contentEdgeInsets = UIEdgeInsetsMake(0.0, back ? 14.0 : 0.0, 0.0, 0.0);
    [button setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [button setTitleShadowColor:[UIColor colorWithWhite:0.0 alpha:0.55]
                       forState:UIControlStateNormal];
    button.titleLabel.shadowOffset = CGSizeMake(0.0, -1.0);
    [button addTarget:target action:action forControlEvents:UIControlEventTouchUpInside];
    return button;
}

@end
