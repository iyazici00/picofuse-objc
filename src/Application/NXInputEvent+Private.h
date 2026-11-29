#pragma once
#include <Application/Application.h>
#include <picofuse/hid.h>

@interface NXInputEvent (Private)
// For other frameworks: an event for a HID event of a key or a touch, from a source,
// or nil if it's another kind
+ (NXInputEvent *)eventWithHIDEvent:(const hid_event_t *)event source:(id)source;
@end
