#include "../Application/NXEventSource+Private.h"
#include "../Application/NXInputEvent+Private.h"
#include "../Application/NXLight+Private.h"
#include "NXMethod+Private.h"
#include <Devices/Devices.h>
#include <picofuse/dev/pimoroni/presto.h>
#include <runtime/gcc/runtime.h>

@interface PimoroniPresto (Touch)
- (dev_presto_t *)presto;
@end

@interface PimoroniPrestoTouch (Private) <NXEventSourcePrivate>
- (id)initWithPresto:(PimoroniPresto *)presto target:(id)target selector:(SEL)selector;
@end

@implementation PimoroniPresto

+ (PimoroniPresto *)presto {
  return [self prestoWithSize:240 rotation:0 clock:PimoroniPrestoClockKeep];
}

+ (PimoroniPresto *)prestoWithSize:(uint16_t)size
                          rotation:(uint16_t)rotation
                             clock:(PimoroniPrestoClock)clock {
  return [[[self alloc] initWithSize:size rotation:rotation clock:clock] autorelease];
}

// The Presto owns its display, so it's freed with the Presto
- (id)initWithSize:(uint16_t)size rotation:(uint16_t)rotation clock:(PimoroniPrestoClock)clock {
  dev_presto_t *presto = NULL;
  if ((size == 240 || size == 480) &&
      (clock == PimoroniPrestoClockKeep || clock == PimoroniPrestoClock150MHz ||
       clock == PimoroniPrestoClock200MHz)) {
    dev_presto_config_t config = {
        .size = size == 480 ? dev_presto_size_480 : dev_presto_size_240,
        .rotation = rotation,
        .clock = clock == PimoroniPrestoClock200MHz   ? dev_presto_clock_200mhz
                 : clock == PimoroniPrestoClock150MHz ? dev_presto_clock_150mhz
                                                      : dev_presto_clock_keep,
    };
    presto = dev_presto_init(&config);
  }
  _presto = presto;
  return [super initWithDisplay:dev_presto_display(presto)];
}

- (NXLight *)backlight {
  return [NXLight lightWithLED:dev_presto_backlight(_presto) owner:self count:1];
}

- (PimoroniPrestoTouch *)touchWithTarget:(id)target selector:(SEL)selector {
  if (target == nil || selector == NULL || NXMethodArguments(selector) != 1) {
    return nil;
  }
  const char *types = object_getMethodTypes(target, selector);
  if (types == NULL || !NXMethodReturnsScalar(types) || !NXMethodTakesObject(types)) {
    return nil;
  }
  return [[[PimoroniPrestoTouch alloc] initWithPresto:self target:target selector:selector]
      autorelease];
}

- (dev_presto_t *)presto {
  return _presto;
}

- (void)deinitDisplay:(pix_display_t *)display {
  (void)display;
  dev_presto_deinit(_presto);
  _presto = NULL;
}

@end

@implementation PimoroniPrestoTouch

- (void)dealloc {
  [_presto release];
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

- (NXString *)description {
  return @"<PimoroniPrestoTouch>";
}

@end

@implementation PimoroniPrestoTouch (Private)

- (id)initWithPresto:(PimoroniPresto *)presto target:(id)target selector:(SEL)selector {
  self = [super init];
  if (self != nil) {
    _presto = [presto retain];
    _target = [target retain];
    _selector = selector;
  }
  return self;
}

// picofuse's touch HID device, which sets up the controller, or NO if it doesn't
// answer
- (BOOL)attachToHID:(hid_t *)hid {
  BOOL attached;
  @synchronized(self) {
    if (_device == NULL) {
      _device = dev_presto_register_hid([_presto presto], hid, NULL);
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

// Touches go to the target, if it's still attached, as it may have been detached
// since the application found it was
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
