/**
 * @file DRMDisplay.h
 * @brief Defines the DRMDisplay class, a whole screen on Linux.
 */
#pragma once
#include "NXDisplay.h"

/**
 * @brief A whole screen on Linux, through a DRM device, such as a Raspberry Pi's
 * display, with nothing else, such as a window system, using it.
 * @ingroup Graphics
 *
 * It's the device's first connected screen, at its preferred size. Opening the device
 * needs read and write access to it, which the video group has. What was on the screen,
 * such as the console, is shown again when it's deallocated.
 *
 * \headerfile DRMDisplay.h Graphics/Graphics.h
 */
@interface DRMDisplay : NXDisplay

/**
 * @brief Returns a display on the first DRM device, /dev/dri/card0, or nil if there's
 * none, it can't be used, or it isn't Linux.
 */
+ (DRMDisplay *)display;

/**
 * @brief Returns a display on a DRM device, such as \@"/dev/dri/card1", or nil.
 */
+ (DRMDisplay *)displayWithDevice:(NXString *)device;

/**
 * @brief Initializes a display on a DRM device, or nil for the first.
 */
- (id)initWithDevice:(NXString *)device;

@end
