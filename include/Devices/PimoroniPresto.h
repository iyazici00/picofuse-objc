/**
 * @file PimoroniPresto.h
 * @brief Defines the PimoroniPresto class, Pimoroni's Presto.
 */
#pragma once
#include <Graphics/NXDisplay.h>

/**
 * @brief The system clock a Presto sets as it starts.
 * @ingroup Devices
 */
typedef enum {
  PimoroniPrestoClockKeep = 0, ///< As it is
  PimoroniPrestoClock150MHz,   ///< 150 MHz, the RP2350's rating
  PimoroniPrestoClock200MHz,   ///< 200 MHz, faster than its rating, for more frames a second
} PimoroniPrestoClock;

/**
 * @brief Pimoroni's Presto: a 480x480 color display, as 240x240 doubled, in SRAM, or
 * 480x480, in two framebuffers in PSRAM which swap, so it doesn't tear.
 * @ingroup Devices
 *
 * Its backlight is on when it's made, and can be changed with -backlight. Setting the
 * system clock changes the clock of peripherals such as UARTs, SPI and PWM, so make it
 * before they're set up.
 *
 * The display runs from interrupts on the core which makes it, which only that core
 * can stop, so the Presto, and its backlight, which retains it, must be released on
 * the same core, or picofuse panics. An application with one worker, as by default,
 * always is.
 *
 * \headerfile PimoroniPresto.h Devices/Devices.h
 */
@interface PimoroniPresto : NXDisplay {
@private
  void *_presto; ///< picofuse's dev_presto_t
}

/**
 * @brief Returns the Presto, 240x240 and upright, at the system clock as it is, or nil
 * if it isn't a Presto, or it's in use.
 */
+ (PimoroniPresto *)presto;

/**
 * @brief Returns the Presto at a size, 240 or 480, a rotation, 0 or 180, and a system
 * clock, or nil if they aren't allowed, it isn't a Presto, or it's in use.
 */
+ (PimoroniPresto *)prestoWithSize:(uint16_t)size
                          rotation:(uint16_t)rotation
                             clock:(PimoroniPrestoClock)clock;

/**
 * @brief Initializes the Presto, as +prestoWithSize:rotation:clock:.
 */
- (id)initWithSize:(uint16_t)size rotation:(uint16_t)rotation clock:(PimoroniPrestoClock)clock;

/**
 * @brief Returns its backlight, which can be dimmed, or turned off. The light retains
 * the Presto, so it's there while the light is.
 */
- (NXLight *)backlight;

@end
