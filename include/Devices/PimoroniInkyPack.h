/**
 * @file PimoroniInkyPack.h
 * @brief Defines the PimoroniInkyPack class, Pimoroni's Pico Inky Pack.
 */
#pragma once
#include <Graphics/NXDisplay.h>

/**
 * @brief Pimoroni's Pico Inky Pack, on a Pico: a 296x128 black and white e-ink display.
 * @ingroup Devices
 *
 * Each redraw refreshes all of it, which takes about four and a half seconds, and it
 * isn't redrawn again until that's done, so it's best changed all at once. Colors are
 * black or white, whichever is nearer. It keeps its picture without power. Its buttons
 * A, B and C, on GP12 to GP14, pressed low, can be read with NXDigitalInput, pulled up.
 *
 * \headerfile PimoroniInkyPack.h Devices/Devices.h
 */
@interface PimoroniInkyPack : NXDisplay {
@private
  void *_pack; ///< picofuse's dev_inkypack_t
}

/**
 * @brief Returns the pack, or nil if it isn't a Pico, or its pins are in use.
 */
+ (PimoroniInkyPack *)inkyPack;

/**
 * @brief Returns the pack, upside down if the rotation is 180.
 * @param rotation 0 or 180 degrees.
 */
+ (PimoroniInkyPack *)inkyPackWithRotation:(uint16_t)rotation;

/**
 * @brief Initializes the pack, as +inkyPackWithRotation:.
 */
- (id)initWithRotation:(uint16_t)rotation;

@end
