/**
 * @file NXStreamSource.h
 * @brief Defines NXStreamSource, which sends a message when a stream can be read or
 * written.
 */
#pragma once
#include "NXEventSource.h"
#include <Foundation/Foundation.h>

/**
 * @brief Sends a message to a target when a stream has something to read, or room to
 * write, as an event source of the application.
 * @ingroup Application
 *
 * \code
 * NXStreamSource *source = [NXStreamSource sourceWithStream:port
 *                                                    target:self
 *                                                  readable:@selector(readable:)
 *                                                  writable:NULL];
 * [[NXApplication sharedApplication] attachEventSource:source];
 *
 * - (void)readable:(NXStream *)stream {
 *   NXString *text = [stream readStringWithLength:128];
 * }
 * \endcode
 *
 * It's a stream device of picofuse's HID while it's attached, and the messages are sent
 * on any of the run loop's workers, with the stream as their argument. A stream is
 * writable again after a write which didn't all fit, once there's room: on a Pico's
 * UART, but never on a host's serial device, whose writes wait until they're taken.
 *
 * Only streams which say when they can be read or written can be attached: a
 * NXSerialPort, and the standard input and output when they're a Pico's UART or a
 * host's terminal, but not RTT or USB. The stream is retained, and has to stay open
 * while it's attached. A stream can only be attached by one source at a time, which
 * includes the standard input or output of another NXStream.
 *
 * \headerfile NXStreamSource.h Application/Application.h
 */
@interface NXStreamSource : NXObject <NXEventSource> {
@private
  NXStream *_stream;     ///< Retained
  id _target;            ///< Retained
  SEL _readable;         ///< Has the stream as its argument, or NULL
  SEL _writable;         ///< Has the stream as its argument, or NULL
  void *_device;         ///< The HID device while it's attached, or NULL
  uintptr_t _attachment; ///< Which attachment it's in, which its HID events carry
  void *_attached;       ///< picofuse's stream while it's attached, or NULL
  NXStreamSource *_next; ///< The next attached source, not retained
}

/**
 * @brief Returns a source for a stream, which isn't attached.
 * @param stream The stream, which is retained.
 * @param target What the messages are sent to, which is retained.
 * @param readable A method of the target which has the stream as its one argument, sent
 * when there's something to read, or NULL.
 * @param writable A method of the target which has the stream as its one argument, sent
 * when there's room to write again, or NULL.
 * @return The source, or nil if the stream or target is nil, both selectors are NULL,
 * or one isn't a method of the target which takes one object.
 */
+ (NXStreamSource *)sourceWithStream:(NXStream *)stream
                              target:(id)target
                            readable:(SEL)readable
                            writable:(SEL)writable;

/**
 * @brief Returns the stream.
 */
- (NXStream *)stream;

/**
 * @brief Returns YES if it's attached, so its messages are sent.
 */
- (BOOL)isAttached;

@end
