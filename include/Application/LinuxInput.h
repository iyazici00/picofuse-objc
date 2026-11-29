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
 * is an NXMoveEvent, in a slot of its own, and a mouse is one in slot 0, which hovers
 * when it's moved with its left button up, at the device's own coordinates, which for
 * a Raspberry Pi's DSI touchscreen are its display's pixels, even when the display's
 * turned with DRMDisplay's rotation. The device's read when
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
 * @brief Returns the device's path.
 */
- (NXString *)path;

/**
 * @brief Returns YES while it's attached, which is while its device is open.
 */
- (BOOL)isAttached;

@end
