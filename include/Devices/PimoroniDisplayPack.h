/**
 * @file PimoroniDisplayPack.h
 * @brief Defines the PimoroniDisplayPack class, Pimoroni's Pico Display Pack.
 */
#pragma once
#include <Graphics/NXDisplay.h>

/**
 * @brief Pimoroni's Pico Display Pack (1.14"), on a Pico: a 135x240 color display.
 * @ingroup Devices
 *
 * Its backlight is on, and its RGB LED off, when it's made, and both can be changed
 * with -backlight and -light. Its buttons A, B, X and Y, on GP12 to GP15, pressed low,
 * can be read with NXDigitalInput, pulled up.
 *
 * \headerfile PimoroniDisplayPack.h Devices/Devices.h
 */
@interface PimoroniDisplayPack : NXDisplay {
@private
  void *_pack; ///< picofuse's dev_picodisplay_t
}

/**
 * @brief Returns the pack, in landscape, 240x135, or nil if it isn't a Pico, or its
 * pins are in use.
 */
+ (PimoroniDisplayPack *)displayPack;

/**
 * @brief Returns the pack at a rotation, in degrees clockwise from portrait: 0, 90,
 * 180 or 270. 90 and 270 are landscape.
 */
+ (PimoroniDisplayPack *)displayPackWithRotation:(uint16_t)rotation;

/**
 * @brief Initializes the pack at a rotation, as +displayPackWithRotation:.
 */
- (id)initWithRotation:(uint16_t)rotation;

/**
 * @brief Returns its RGB LED, which can be colored and dimmed. The light retains the
 * pack, so it's there while the light is.
 */
- (NXLight *)light;

/**
 * @brief Returns its backlight, which can be dimmed, or turned off. The light retains
 * the pack, so it's there while the light is.
 */
- (NXLight *)backlight;

@end
