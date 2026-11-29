#include "../Application/NXApplication+Private.h"
#include "../Application/NXEventSource+Private.h"
#include "../Application/NXInputEvent+Private.h"
#include "NXMethod+Private.h"
#include <Graphics/Graphics.h>
#include <picofuse/dev/sdl.h>
#include <picofuse/hid.h>
#include <runtime/gcc/runtime.h>

@interface SDLInput (Private) <NXEventSourcePrivate>
@end

@implementation SDLInput

+ (SDLInput *)inputWithTarget:(id)target selector:(SEL)selector {
  if (target == nil || selector == NULL || NXMethodArguments(selector) != 1) {
    return nil;
  }
  const char *types = object_getMethodTypes(target, selector);
  if (types == NULL || !NXMethodReturnsScalar(types) || !NXMethodTakesObject(types)) {
    return nil;
  }
  SDLInput *input = [[[self alloc] init] autorelease];
  if (input != nil) {
    input->_target = [target retain];
    input->_selector = selector;
  }
  return input;
}

- (void)dealloc {
  [_target release];
  [super dealloc];
}

- (BOOL)isAttached {
  BOOL attached;
  @synchronized(self) {
    attached = _device != NULL;
  }
  return attached;
}

@end

@implementation SDLInput (Private)

// picofuse's SDL HID device, of which there's one at a time
- (BOOL)attachToHID:(hid_t *)hid {
  BOOL attached;
  @synchronized(self) {
    if (_device == NULL) {
      _device = dev_sdl_register_hid(hid, NULL);
    }
    attached = _device != NULL;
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
}

- (BOOL)ownsEvent:(hid_event_t *)event {
  BOOL owns;
  @synchronized(self) {
    owns = _device != NULL && event->device == _device;
  }
  return owns;
}

// Quitting terminates the application; keys and moves go to the target, if it's still
// attached, as it may have been detached since the application found it was
- (void)handleEvent:(hid_event_t *)event {
  if (![self ownsEvent:event]) {
    return;
  }
  if (event->type == hid_event_type_signal) {
    [[NXApplication sharedApplication] terminateWithStatus:0];
    return;
  }
  NXInputEvent *input = [NXInputEvent eventWithHIDEvent:event source:self];
  if (input == nil) {
    return;
  }
  [self retain];
  void (*imp)(void) = (void (*)(void))objc_msg_lookup(_target, _selector);
  ((void (*)(id, SEL, id))imp)(_target, _selector, input);
  [self release];
}

@end
