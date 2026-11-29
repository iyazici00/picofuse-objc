#include "../Application/NXApplication+Private.h"
#include "../Application/NXEventSource+Private.h"
#include "../Application/NXInputEvent+Private.h"
#include "NXMethod+Private.h"
#include <Devices/Devices.h>
#include <picofuse/dev/sdl.h>
#include <picofuse/hid.h>
#include <runtime/gcc/runtime.h>

// NXDisplay's event source methods, which draw it, which this extends with its HID
@interface NXDisplay (Private) <NXEventSourcePrivate>
@end

@implementation SDLWindow

+ (SDLWindow *)windowWithTitle:(NXString *)title size:(NXSize)size {
  return [[[self alloc] initWithTitle:title size:size hidden:NO] autorelease];
}

- (id)initWithTitle:(NXString *)title size:(NXSize)size hidden:(BOOL)hidden {
  pix_display_t *display = NULL;
  if (size.width > 0 && size.height > 0) {
    display = dev_sdl_init(title == nil ? NULL : [title cStr],
                           (pix_size_t){.w = size.width, .h = size.height}, PIX_FMT_RGB888,
                           hidden ? dev_sdl_hidden : dev_sdl_centered);
  }
  return [super initWithDisplay:display];
}

- (void)dealloc {
  [_target release];
  [super dealloc];
}

- (BOOL)setTarget:(id)target selector:(SEL)selector {
  if (target != nil) {
    if (selector == NULL || NXMethodArguments(selector) != 1) {
      return NO;
    }
    const char *types = object_getMethodTypes(target, selector);
    if (types == NULL || !NXMethodReturnsScalar(types) || !NXMethodTakesObject(types)) {
      return NO;
    }
  }
  id old;
  @synchronized(self) {
    old = _target;
    _target = [target retain];
    _selector = target == nil ? NULL : selector;
  }
  [old release];
  return YES;
}

// Drawn, and its HID device, which quits when it's closed, of which there's one at a
// time
- (BOOL)attachToHID:(hid_t *)hid {
  if (![super attachToHID:hid]) {
    return NO;
  }
  BOOL attached;
  @synchronized(self) {
    if (_device == NULL) {
      _device = dev_sdl_register_hid(hid, NULL);
    }
    attached = _device != NULL;
  }
  if (!attached) {
    [super detachFromHID:hid];
  }
  return attached;
}

- (void)detachFromHID:(hid_t *)hid {
  @synchronized(self) {
    if (_device != NULL) {
      hid_deregister(hid, _device);
      _device = NULL;
    }
  }
  [super detachFromHID:hid];
}

- (BOOL)ownsEvent:(hid_event_t *)event {
  BOOL owns;
  @synchronized(self) {
    owns = _device != NULL && event->device == _device;
  }
  return owns;
}

// Quitting terminates the application; keys and moves go to the target, if there is
// one, and it's still attached, as it may have been detached since the application
// found it was
- (void)handleEvent:(hid_event_t *)event {
  if (![self ownsEvent:event]) {
    return;
  }
  if (event->type == hid_event_type_signal) {
    [[NXApplication sharedApplication] terminateWithStatus:0];
    return;
  }
  id target;
  SEL selector;
  @synchronized(self) {
    target = [_target retain];
    selector = _selector;
  }
  NXInputEvent *input = target == nil ? nil : [NXInputEvent eventWithHIDEvent:event source:self];
  if (input != nil) {
    void (*imp)(void) = (void (*)(void))objc_msg_lookup(target, selector);
    ((void (*)(id, SEL, id))imp)(target, selector, input);
  }
  [target release];
}

- (NXString *)description {
  return @"<SDLWindow>";
}

@end
