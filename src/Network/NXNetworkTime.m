#include "../Application/NXEventDispatch+Private.h"
#include "../Application/NXEventSource+Private.h"
#include "NXMethod+Private.h"
#include "NXNetwork+Private.h"
#include <picofuse/net.h>
#include <runtime/gcc/runtime.h>

// How long it waits for a reply, once its server's found
#define TIMEOUT_MS 3000

@interface NXNetworkTime (Private) <NXEventSourcePrivate>
@end

@implementation NXNetworkTime

+ (NXNetworkTime *)defaultTime {
  return [self timeWithHost:nil interval:0];
}

// picofuse's NTP handle is a singleton, so there's one at a time, until it's
// released
+ (NXNetworkTime *)timeWithHost:(NXString *)host interval:(NXDuration)interval {
  if (interval < 0) {
    return nil;
  }
  NXEventDispatch *dispatch = [[[NXEventDispatch alloc] init] autorelease];
  if (dispatch == nil) {
    return nil;
  }
  net_ntp_t *ntp = host == nil ? net_ntp_init(NULL, 0, TIMEOUT_MS)
                               : net_ntp_init_host([host cStr], 0, TIMEOUT_MS);
  if (ntp == NULL) {
    return nil;
  }
  NXNetworkTime *time = [[[self alloc] init] autorelease];
  if (time == nil) {
    net_ntp_deinit(ntp);
    return nil;
  }
  time->_dispatch = [dispatch retain];
  time->_ntp = ntp;
  time->_host = [host copy];
  time->_interval = interval == 0 ? NXHour : interval;
  return time;
}

- (void)dealloc {
  net_ntp_deinit(_ntp);
  [_dispatch release];
  [_target release];
  [_host release];
  [super dealloc];
}

- (NXString *)host {
  return _host;
}

- (NXDuration)interval {
  return _interval;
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

- (BOOL)isAttached {
  BOOL attached;
  @synchronized(self) {
    attached = _device != NULL;
  }
  return attached;
}

- (NXString *)description {
  return [NXString stringWithFormat:@"<NXNetworkTime %@>",
                                    _host != nil ? _host : @"time.cloudflare.com"];
}

@end

@implementation NXNetworkTime (Private)

// picofuse's NTP HID device, which asks as it's attached, and then at the interval
- (BOOL)attachToHID:(hid_t *)hid {
  BOOL attached;
  @synchronized(self) {
    if (_device == NULL) {
      NXDuration ms = (_interval - 1) / NXMillisecond + 1;
      uint32_t interval = ms > UINT32_MAX ? UINT32_MAX : (uint32_t)ms;
      _device = net_ntp_register_hid(hid, _ntp, interval, NULL);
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

// The time goes to the target, if there is one, while it's attached. Its target's
// taken under its lock, and the message is sent outside it, so the target can
// attach or detach sources; detaching waits for it - see NXEventDispatch.
- (void)handleEvent:(hid_event_t *)event {
  sys_date_t date;
  id target;
  SEL selector;
  id previous;
  @synchronized(self) {
    if (_device == NULL || event->device != _device || _target == nil ||
        !net_ntp_event_date(event, &date)) {
      return;
    }
    target = [_target retain];
    selector = _selector;
    previous = [_dispatch enter];
  }
  NXNetworkEvent *e = [NXNetworkEvent
      eventWithDate:[NXDate dateWithSeconds:date.seconds nanoseconds:date.nanoseconds]
             source:self];
  if (e != nil) {
    void (*imp)(void) = (void (*)(void))objc_msg_lookup(target, selector);
    ((void (*)(id, SEL, id))imp)(target, selector, e);
  }
  [target release];
  [_dispatch leave:previous];
}

- (void)waitForMessages {
  [_dispatch wait];
}

@end
