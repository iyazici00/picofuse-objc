/**
 * @file SDLDisplay.h
 * @brief Defines the SDLDisplay class, a display in a window.
 */
#pragma once
#include <Graphics/NXDisplay.h>

/**
 * @brief A display in a window, on a Mac or Linux with SDL 2.
 * @ingroup Devices
 *
 * Its pixels are 24-bit RGB. Closing the window doesn't terminate the application yet:
 * Ctrl-C does, with NXApplicationFeatureSignals.
 *
 * \headerfile SDLDisplay.h Devices/Devices.h
 */
@interface SDLDisplay : NXDisplay

/**
 * @brief Returns a display in a new window, or nil where there's no SDL, such as on a
 * Pico, or no window can be made.
 * @param title The window's title, or nil for the program's name.
 * @param size Its size, in pixels.
 */
+ (SDLDisplay *)displayWithTitle:(NXString *)title size:(NXSize)size;

/**
 * @brief Initializes a display in a new window, as +displayWithTitle:size:.
 */
- (id)initWithTitle:(NXString *)title size:(NXSize)size;

@end
