/**
 * @file LinuxInput.h
 * @brief Defines the LinuxInput class, a Linux input device, such as a keyboard or a
 * touchscreen.
 */
#pragma once
#include "NXEventSource.h"
#include <Foundation/Foundation.h>

/**
 * @brief A Linux input device, such as a keyboard or a touchscreen, as an event source
 * of the application, which sends a message to a target for each key and touch.
 * @ingroup Application
 *
 * While it's attached with -[NXApplication attachEventSource:], each key pressed,
 * repeating or released is an NXKeyEvent, and each finger pressed, moved or released
 * is an NXMoveEvent, in a slot of its own, at the device's own coordinates, which for
 * a Raspberry Pi's DSI touchscreen are its display's pixels. The device's read when
 * it's ready, not polled, and the message is sent on any of the run loop's workers,
 * with the event as its argument.
 *
 * \code
 * LinuxInput *touch = [LinuxInput inputWithPath:@"/dev/input/event6"
 *                                        target:self
 *                                      selector:@selector(input:)];
 * [[NXApplication sharedApplication] attachEventSource:touch];
 * \endcode
 *
 * Reading a device needs root, or membership of the input group. Its event number can
 * change between boots, so a name in /dev/input/by-id/ or /dev/input/by-path/ is
 * steadier. Anywhere but Linux, it can't attach.
 *
 * \headerfile LinuxInput.h Application/Application.h
 */
@interface LinuxInput : NXObject <NXEventSource> {
@private
  NXString *_path; ///< The device
  id _target;      ///< Retained
  SEL _selector;   ///< Has an NXInputEvent as its argument
  void *_device;   ///< picofuse's evdev HID device while it's attached, or NULL
  uint16_t _rotation; ///< Degrees its display's turned clockwise
}

/**
 * @brief Returns an input for a device, which isn't attached, or nil if there's no
 * path, or the selector isn't a method of the target which takes one object.
 * @param path The device, such as \@"/dev/input/event0", which is opened when it's
 * attached, and closed when it's detached.
 * @param target What the message is sent to, which is retained.
 * @param selector A method of the target which has an NXInputEvent as its one argument,
 * such as -input:.
 */
+ (LinuxInput *)inputWithPath:(NXString *)path target:(id)target selector:(SEL)selector;

/**
 * @brief Returns an input for a touchscreen whose points are turned to match a picture
 * which is turned, as +inputWithPath:target:selector:.
 * @param rotation Degrees the picture is turned clockwise on the touchscreen - 0, 90,
 * 180 or 270 - as DRMDisplay takes it, which its points are turned back from, so
 * they're the picture's. It's the touchscreen's own, which needn't be its display's, as
 * its axes may run another way: on a Raspberry Pi's DSI display turned 180, it's 0. The
 * touchscreen's size, which turning it needs, is what it reports.
 * @return The input, or nil, including for another rotation.
 */
+ (LinuxInput *)inputWithPath:(NXString *)path
                     rotation:(uint16_t)rotation
                       target:(id)target
                     selector:(SEL)selector;

/**
 * @brief Returns how its points are turned.
 */
- (uint16_t)rotation;

/**
 * @brief Returns the device's path.
 */
- (NXString *)path;

/**
 * @brief Returns YES while it's attached, which is while its device is open.
 */
- (BOOL)isAttached;

@end
