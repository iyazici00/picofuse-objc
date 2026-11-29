#include "../Application/NXEventSource+Private.h"
#include "../Application/NXInputEvent+Private.h"
#include "NXMethod+Private.h"
#include <Devices/Devices.h>
#include <picofuse/hid.h>
#include <runtime/gcc/runtime.h>

@interface LinuxInput (Private) <NXEventSourcePrivate>
@end

@implementation LinuxInput

+ (LinuxInput *)inputWithPath:(NXString *)path target:(id)target selector:(SEL)selector {
  if (path == nil || target == nil || selector == NULL || NXMethodArguments(selector) != 1) {
    return nil;
  }
  const char *types = object_getMethodTypes(target, selector);
  if (types == NULL || !NXMethodReturnsScalar(types) || !NXMethodTakesObject(types)) {
    return nil;
  }
  LinuxInput *input = [[[self alloc] init] autorelease];
  if (input != nil) {
    input->_path = [path copy];
    input->_target = [target retain];
    input->_selector = selector;
  }
  return input;
}

- (void)dealloc {
  [_path release];
  [_target release];
  [super dealloc];
}

- (NXString *)path {
  return _path;
}


- (void)setPointerSize:(NXSize)size rotation:(uint16_t)rotation {
  @synchronized(self) {
    _size = size;
    _pointerRotation = rotation;
  }
}

- (void)setPointerSpeed:(float)speed {
  @synchronized(self) {
    _pointerSpeed = speed;
  }
}

- (void)setExclusive:(BOOL)exclusive {
  @synchronized(self) {
    _exclusive = exclusive;
  }
}

- (BOOL)isAttached {
  BOOL attached;
  @synchronized(self) {
    attached = _device != NULL;
  }
  return attached;
}

- (NXString *)description {
  return [NXString stringWithFormat:@"<LinuxInput %@>", _path];
}

@end

@implementation LinuxInput (Private)

// picofuse's evdev HID device, which opens the device, or NO if it can't be, or it
// isn't Linux
- (BOOL)attachToHID:(hid_t *)hid {
  BOOL attached;
  @synchronized(self) {
    if (_device == NULL) {
      hid_evdev_config_t config = {.width = _size.width,
                                   .height = _size.height,
                                   .exclusive = _exclusive ? true : false,
                                   .pointer_rotation = _pointerRotation,
                                   .pointer_speed = _pointerSpeed};
      _device = hid_register_evdev(hid, [_path cStr], &config, NULL);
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

// Keys and moves go to the target, if it's still attached, as it may have been
// detached since the application found it was
- (void)handleEvent:(hid_event_t *)event {
  if (![self ownsEvent:event]) {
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
