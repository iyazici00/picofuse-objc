/**
 * @file NXLight.h
 * @brief Defines NXLight, an LED or a chain of them.
 */
#pragma once
#include <Foundation/Foundation.h>

/**
 * @brief An LED, or a chain of NeoPixels, which is turned on and off, dimmed, colored,
 * or blinked.
 * @ingroup Application
 *
 * It's an LED of picofuse's hardware, which can be a pin which is on or off, a pin
 * driven by PWM, which can be dimmed, an RGB LED on three pins driven by PWM, which
 * can be colored, a chain of NeoPixels, which can each be colored, the LED of a Pico
 * W's Wi-Fi chip, or a Linux LED device. A device can have lights of its own too, such
 * as -[PimoroniDisplayPack light].
 *
 * \code
 * NXLight *light = [NXLight default];
 * [light setBoolValue:YES];
 * [light blinkWithInterval:250 * NXMillisecond repeats:YES];
 * \endcode
 *
 * Only an RGB LED and a chain of NeoPixels have colors: any other light takes a color
 * as a brightness, from how bright the color looks, times its opacity. Only PWM, RGB
 * and NeoPixels can be dimmed: any other light is on at any brightness but zero. An RGB
 * LED or a NeoPixel turned on is white, and dimming one keeps its color.
 *
 * A light blinks while an application which NXApplicationMain started runs, as its run
 * loop polls picofuse's hardware, which turns it on and off. Only one blink is running for a light at a
 * time, even for a chain of NeoPixels, and setting it, or clearing it, stops it.
 *
 * Lights need picofuse's hardware to have started, which NXApplicationMain does before
 * it makes the delegate, or hw_init() does. It's the light's from when it's made until
 * it's deallocated, and its pins are released then.
 *
 * \headerfile NXLight.h Application/Application.h
 */
@interface NXLight : NXObject {
@private
  void *_led;     ///< picofuse's LED
  void *_gpio[3]; ///< The pins, if the light made them, or NULL
  void *_pwm[3];  ///< The PWMs, if the light made them, or NULL
  id _owner;      ///< What owns the LED, if the light didn't make it, which is retained
  uint8_t _count; ///< The number of LEDs
}

/**
 * @brief Returns the board's own LED.
 * @return The light, or nil if there's none. A Pico's is a pin, a Pico W's is its Wi-Fi
 * chip's and a Presto's is a chain of NeoPixels. On Linux it's the device "ACT", as a
 * Raspberry Pi names its activity LED, or else "led0", which need root, or a udev rule
 * which gives the gpio group their files: see picofuse's README, "LEDs on Linux". A
 * Mac has none.
 */
+ (NXLight *)default;

/**
 * @brief Returns an LED on a pin of bank 0, which is on or off.
 * @return The light, which is off, or nil if the pin can't be an output.
 */
+ (NXLight *)binaryWithPin:(uint8_t)pin;

/**
 * @brief Returns an LED on a pin of bank 0 driven by PWM, which can be dimmed.
 * @return The light, which is off, or nil if the pin can't be driven by PWM.
 */
+ (NXLight *)pwmWithPin:(uint8_t)pin;

/**
 * @brief Returns an RGB LED on three pins of bank 0 driven by PWM, which can be colored
 * and dimmed.
 * @param red The red LED's pin.
 * @param green The green LED's pin.
 * @param blue The blue LED's pin.
 * @param inverted NO if a pin's LED is lit by a high output, as where they share a
 * cathode, or YES if it's lit by a low one, as where they share an anode.
 * @return The light, which is off, or nil if a pin can't be driven by PWM, or two are
 * the same.
 */
+ (NXLight *)rgbWithRedPin:(uint8_t)red
                  greenPin:(uint8_t)green
                   bluePin:(uint8_t)blue
                  inverted:(BOOL)inverted;

/**
 * @brief Returns a chain of NeoPixels, or WS2812s, whose data is on a pin of bank 0.
 * @param pin The pin.
 * @param count The number of NeoPixels in the chain, from 1.
 * @return The light, which is off, or nil if there are none, or the pin can't drive
 * them, such as on a Mac or Linux.
 */
+ (NXLight *)neopixelWithPin:(uint8_t)pin count:(uint8_t)count;

/**
 * @brief Returns a Linux LED device, by its name in /sys/class/leds, such as @"ACT".
 * @return The light, or nil if there's no such device, it can't be controlled, which
 * needs root or picofuse's udev rule, or it isn't Linux. Its trigger is set back as it was when it's
 * deallocated.
 */
+ (NXLight *)deviceWithName:(NXString *)name;

/**
 * @brief Returns the number of LEDs, which is more than 1 for a chain of NeoPixels.
 */
- (size_t)count;

/**
 * @brief Turns it on or off, or every LED of a chain, and stops a blink.
 */
- (void)setBoolValue:(BOOL)value;

/**
 * @brief Turns an LED of a chain on or off, and stops a blink.
 */
- (void)setBoolValue:(BOOL)value atIndex:(size_t)index;

/**
 * @brief Dims it, or every LED of a chain, and stops a blink.
 * @param brightness From 0, which is off, to 1, which is full, clamped.
 */
- (void)setBrightness:(float)brightness;

/**
 * @brief Dims an LED of a chain, and stops a blink.
 */
- (void)setBrightness:(float)brightness atIndex:(size_t)index;

/**
 * @brief Colors it, or every LED of a chain, and stops a blink.
 * @param color The color, where nil is off.
 */
- (void)setColor:(NXColor *)color;

/**
 * @brief Colors an LED of a chain, and stops a blink.
 */
- (void)setColor:(NXColor *)color atIndex:(size_t)index;

/**
 * @brief Blinks it, starting off, and turning on and off every interval.
 * @param interval How long it's on, and off, for, rounded up to a millisecond.
 * @param repeats YES to blink until it's set or cleared, or NO to turn on once, after
 * the interval, and stay on.
 * @return YES if it blinks, or NO if the interval isn't more than zero, or it can't.
 */
- (BOOL)blinkWithInterval:(NXDuration)interval repeats:(BOOL)repeats;

/**
 * @brief Blinks an LED of a chain, in its color, at full brightness. Only one LED of a
 * chain blinks at a time.
 */
- (BOOL)blinkWithInterval:(NXDuration)interval repeats:(BOOL)repeats atIndex:(size_t)index;

/**
 * @brief Turns it off, or every LED of a chain, and stops a blink.
 */
- (void)clear;

@end
