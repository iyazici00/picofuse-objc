/**
 * @file NXColor.h
 * @brief Defines the NXColor class, for colors with opacity.
 */
#pragma once
#include <picofuse/pix/color.h>
#include <stdint.h>

/**
 * @brief A color: red, green and blue, with an opacity.
 * @ingroup Foundation
 *
 * A color is a pix_color_t of picofuse, 0xRRGGBBAA, so each part is one of 256
 * levels. Parts given as floats are from 0 to 1, and are clamped to that.
 *
 * \code
 * NXColor *orange = [NXColor colorWithRed:1 green:0.5f blue:0 opacity:1];
 * NXColor *same = [NXColor colorWithHex:@"#FF8000"];
 * NXColor *faint = [orange colorWithOpacity:0.25f];
 * \endcode
 *
 * A color can't change, so any number of threads can use it at once. See
 * \ref foundation_threads.
 *
 * \headerfile NXColor.h Foundation/Foundation.h
 */
@interface NXColor : NXObject {
@private
  pix_color_t _rgba;
}

/**
 * @brief Returns an opaque color from its red, green and blue, from 0 to 1.
 */
+ (NXColor *)colorWithRed:(float)red green:(float)green blue:(float)blue;

/**
 * @brief Returns a color from its red, green, blue and opacity, from 0 to 1, where an
 * opacity of 0 is transparent.
 */
+ (NXColor *)colorWithRed:(float)red green:(float)green blue:(float)blue opacity:(float)opacity;

/**
 * @brief Returns a color from hexadecimal, as in CSS.
 * @param hex "#RGB", "#RRGGBB", or "#RRGGBBAA" with the opacity last, where the "#" is
 * optional, and letters can be either case. The first is "#RRGGBB" with each digit
 * repeated, so "#F80" is "#FF8800".
 * @return The color, which is opaque unless its opacity is given, or nil if it isn't
 * one of these.
 */
+ (NXColor *)colorWithHex:(NXString *)hex;

/**
 * @brief Returns a color from a pix_color_t of picofuse, 0xRRGGBBAA.
 */
+ (NXColor *)colorWithRGBA:(pix_color_t)rgba;

/**
 * @brief Returns opaque black.
 */
+ (NXColor *)blackColor;

/**
 * @brief Returns opaque white.
 */
+ (NXColor *)whiteColor;

/**
 * @brief Returns opaque red.
 */
+ (NXColor *)redColor;

/**
 * @brief Returns opaque green.
 */
+ (NXColor *)greenColor;

/**
 * @brief Returns opaque blue.
 */
+ (NXColor *)blueColor;

/**
 * @brief Returns transparent black, which is no color.
 */
+ (NXColor *)clearColor;

/**
 * @brief Returns the red, from 0 to 1.
 */
- (float)red;

/**
 * @brief Returns the green, from 0 to 1.
 */
- (float)green;

/**
 * @brief Returns the blue, from 0 to 1.
 */
- (float)blue;

/**
 * @brief Returns the opacity, from 0, which is transparent, to 1, which is opaque.
 */
- (float)opacity;

/**
 * @brief Returns the color as a pix_color_t of picofuse, 0xRRGGBBAA.
 */
- (pix_color_t)rgbaValue;

/**
 * @brief Returns the same color with another opacity, from 0 to 1.
 */
- (NXColor *)colorWithOpacity:(float)opacity;

/**
 * @brief Returns YES if the other is a color with the same parts.
 */
- (BOOL)isEqual:(id)other;

/**
 * @brief Returns the color in hexadecimal, as "#RRGGBB", or "#RRGGBBAA" unless it's
 * opaque, in capitals.
 */
- (NXString *)description;

@end
