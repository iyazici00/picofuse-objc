/**
 * @file SDLInput.h
 * @brief Defines the SDLInput class, the keyboard and mouse of SDL's windows.
 */
#pragma once
#include <Application/Application.h>

/**
 * @brief The keyboard and mouse of SDLDisplay's windows, on a Mac or Linux with SDL 2, as
 * an event source of the application, which sends a message to a target for each key
 * and move.
 * @ingroup Graphics
 *
 * While it's attached with -[NXApplication attachEventSource:], each key pressed,
 * repeating or released in a window with the focus is an NXKeyEvent, and the left mouse
 * button pressed, moved while it's pressed, or released is an NXMoveEvent, in slot 0.
 * Moving without it pressed is an NXMoveEvent too, of NXMovePhaseHover. The message is sent on any of the run loop's
 * workers, with the event as its argument.
 *
 * Closing the last window, or Cmd-Q on a Mac, terminates the application, with status
 * 0. Without an SDLInput attached, closing a window does nothing.
 *
 * \code
 * SDLInput *input = [SDLInput inputWithTarget:self selector:@selector(input:)];
 * [[NXApplication sharedApplication] attachEventSource:input];
 * \endcode
 *
 * There's one SDL keyboard and mouse, so one SDLInput can be attached at a time.
 *
 * \headerfile SDLInput.h Graphics/Graphics.h
 */
@interface SDLInput : NXObject <NXEventSource> {
@private
  id _target;    ///< Retained
  SEL _selector; ///< Has an NXInputEvent as its argument
  void *_device; ///< picofuse's SDL HID device while it's attached, or NULL
}

/**
 * @brief Returns the input, which isn't attached, or nil if the selector isn't a
 * method of the target which takes one object.
 * @param target What the message is sent to, which is retained.
 * @param selector A method of the target which has an NXInputEvent as its one argument,
 * such as -input:.
 */
+ (SDLInput *)inputWithTarget:(id)target selector:(SEL)selector;

/**
 * @brief Returns YES while it's attached.
 */
- (BOOL)isAttached;

@end
