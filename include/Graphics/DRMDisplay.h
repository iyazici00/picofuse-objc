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
 * It's the device's first connected screen, at its preferred size, which can be turned,
 * for a screen which is mounted turned. A LinuxInput for its touchscreen has a rotation
 * of its own, which needn't be the same: on a Raspberry Pi's DSI display turned 180,
 * its touchscreen isn't turned at all. Opening the device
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
 * @brief Returns a display on a DRM device, or nil for the first, turned.
 * @param rotation Degrees its picture's turned clockwise - 0, 90, 180 or 270. 90 and
 * 270 swap its width and height.
 * @return The display, or nil, including for another rotation.
 */
+ (DRMDisplay *)displayWithDevice:(NXString *)device rotation:(uint16_t)rotation;

/**
 * @brief Initializes a display on a DRM device, or nil for the first.
 */
- (id)initWithDevice:(NXString *)device;

/**
 * @brief Initializes a display on a DRM device, or nil for the first, turned, as
 * +displayWithDevice:rotation:.
 */
- (id)initWithDevice:(NXString *)device rotation:(uint16_t)rotation;

@end
