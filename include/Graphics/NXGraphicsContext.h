/**
 * @file NXGraphicsContext.h
 * @brief Defines the NXGraphicsContext class, for drawing on a display.
 */
#pragma once
#include <Foundation/NXGeometry.h>

/**
 * @brief What a display is drawn with, while it's being drawn: a display gives it to
 * its delegate's -display:drawRect:inContext:, and it can't be drawn with after that
 * returns.
 * @ingroup Graphics
 *
 * Drawing is clipped to the display. A color with an opacity under 1 is blended onto
 * what's there, unless blending is turned off, when it replaces it. A display which
 * has fewer colors, such as an e-ink one, shows the nearest it has.
 *
 * \code
 * - (void)display:(NXDisplay *)display drawRect:(NXRect)rect inContext:(NXGraphicsContext *)context {
 *   [context fillWithColor:[NXColor whiteColor]];
 *   [context fillRect:NXMakeRect(10, 10, 40, 20) withColor:[NXColor redColor]];
 *   [context drawLineFrom:NXMakePoint(0, 0) to:NXMakePoint(50, 50) withColor:[NXColor blackColor]];
 * }
 * \endcode
 *
 * \headerfile NXGraphicsContext.h Graphics/Graphics.h
 */
@interface NXGraphicsContext : NXObject {
@private
  void *_bitmap; ///< The pix bitmap while it's drawing, or NULL
}

/**
 * @brief Returns the size of what's drawn on, which is the display's.
 */
- (NXSize)size;

/**
 * @brief Returns YES if a color with an opacity under 1 is blended, the default, or NO
 * if it replaces what's there.
 */
- (BOOL)blending;

/**
 * @brief Sets whether a color with an opacity under 1 is blended, or replaces what's
 * there. It's YES again each time a display is drawn.
 */
- (void)setBlending:(BOOL)blending;

/**
 * @brief Fills everything with a color.
 */
- (void)fillWithColor:(NXColor *)color;

/**
 * @brief Fills a rectangle with a color.
 */
- (void)fillRect:(NXRect)rect withColor:(NXColor *)color;

/**
 * @brief Draws a line one pixel wide, including both ends.
 */
- (void)drawLineFrom:(NXPoint)from to:(NXPoint)to withColor:(NXColor *)color;

/**
 * @brief Sets a pixel to a color.
 */
- (void)setColor:(NXColor *)color atPoint:(NXPoint)point;

/**
 * @brief Returns the color of a pixel, or nil if it's outside, or it isn't drawing.
 */
- (NXColor *)colorAtPoint:(NXPoint)point;

@end
