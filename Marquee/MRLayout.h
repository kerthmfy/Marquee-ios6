//
//  MRLayout.h
//  Marquee
//
//  Universal metrics for the iPhone and iPad layouts. Foundation and
//  CoreGraphics only: callers pass the idiom, bounds, orientation, and
//  available height. This file must never import UIKit or read UIDevice or
//  UIScreen so the macOS test harness can exercise every value.
//

#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>

typedef NS_ENUM(NSInteger, MRDeviceClass) {
    MRDeviceClassPhone = 0,
    MRDeviceClassTablet
};

typedef NS_ENUM(NSInteger, MRLayoutOrientation) {
    MRLayoutOrientationPortrait = 0,
    MRLayoutOrientationLandscape
};

@interface MRLayout : NSObject

+ (MRDeviceClass)deviceClassForIdiom:(NSInteger)idiom;
+ (MRLayoutOrientation)orientationForSize:(CGSize)size;
+ (CGFloat)heroSideInsetForDeviceClass:(MRDeviceClass)deviceClass;
+ (CGFloat)rowSideInsetForDeviceClass:(MRDeviceClass)deviceClass;
+ (CGFloat)posterCardWidthForDeviceClass:(MRDeviceClass)deviceClass;
+ (CGFloat)posterCardImageHeightForDeviceClass:(MRDeviceClass)deviceClass;
+ (CGFloat)posterCardHeightForDeviceClass:(MRDeviceClass)deviceClass;
+ (CGFloat)posterCardGapForDeviceClass:(MRDeviceClass)deviceClass;
+ (CGFloat)posterRowHeightForDeviceClass:(MRDeviceClass)deviceClass;
+ (CGFloat)heroHeightForDeviceClass:(MRDeviceClass)deviceClass
                         orientation:(MRLayoutOrientation)orientation
                     availableHeight:(CGFloat)availableHeight;
+ (CGFloat)rowHeaderHeightForDeviceClass:(MRDeviceClass)deviceClass;
+ (CGFloat)contentMaxWidthForDeviceClass:(MRDeviceClass)deviceClass;
// Offset from a full-width bar's left edge to the start of the centred content
// column. Zero when the bar is the column (iPhone), positive on wider screens.
+ (CGFloat)contentColumnInsetForWidth:(CGFloat)width
                          deviceClass:(MRDeviceClass)deviceClass;
+ (CGFloat)modalContentMaxWidthForDeviceClass:(MRDeviceClass)deviceClass;
+ (CGFloat)tabBarSelectionWidthForWidth:(CGFloat)width itemCount:(NSInteger)count;

@end
