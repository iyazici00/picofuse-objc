#include "../Application/NXApplication+Private.h"
#include "../Application/NXEventDispatch+Private.h"
#include "../Application/NXEventSource+Private.h"
#include "NXMethod+Private.h"
#include "NXNetwork+Private.h"
#include <picofuse/net.h>
#include <runtime/gcc/runtime.h>
#include <string.h>

@interface NXNetworkInterface (Private) <NXEventSourcePrivate>
- (id)initWithWiFi:(hw_wifi_t *)wifi country:(NXString *)country;
- (void)replaceWiFi:(hw_wifi_t *)wifi;
@end

// The radio, which is made once, for one country, and kept
static NXNetworkInterface *default_interface = nil;

@implementation NXNetworkInterface

+ (NXNetworkInterface *)defaultInterface {
  return [self defaultWithCountryCode:nil];
}

+ (NXNetworkInterface *)defaultWithCountryCode:(NXString *)code {
  // Two letters, in capitals
  const char *c = code == nil ? "XX" : [code cStr];
  if (strlen(c) != 2) {
    return nil;
  }
  char upper[3] = {0};
  for (int i = 0; i < 2; i++) {
    char ch = c[i];
    if (ch >= 'a' && ch <= 'z') {
      ch = (char)(ch - 'a' + 'A');
    }
    if (ch < 'A' || ch > 'Z') {
      return nil;
    }
    upper[i] = ch;
  }
  NXString *country = [NXString stringWithCString:upper];
  if (country == nil) {
    return nil;
  }

  // The radio has one handle, so one which can't be wrapped is released, or it
  // couldn't be started again
  NXNetworkInterface *interface = nil;
  @synchronized([NXNetworkInterface class]) {
    if (default_interface == nil) {
      hw_wifi_t *wifi;
      @synchronized(NXApplicationHardwareLock()) {
        wifi = hw_wifi_init_client(upper);
      }
      if (wifi != NULL) {
        default_interface = [[NXNetworkInterface alloc] initWithWiFi:wifi country:country];
        if (default_interface == nil) {
          @synchronized(NXApplicationHardwareLock()) {
            hw_wifi_deinit(wifi);
          }
        }
      }
    }
    if (default_interface != nil && [default_interface->_country isEqual:country]) {
      interface = default_interface;
    }
  }
  return interface;
}

- (void)dealloc {
  [_dispatch release];
  [_target release];
  [_country release];
  [super dealloc];
}

- (NXString *)countryCode {
  return _country;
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

// The radio's handle changes between a client and an access point, so it's used
// under the lock
- (BOOL)scan {
  BOOL ok;
  @synchronized(self) {
    ok = hw_wifi_scan(_wifi);
  }
  return ok;
}

- (BOOL)joinNetwork:(NXWirelessNetwork *)network password:(NXString *)password {
  NXString *name = [network name];
  if (name == nil || [name cStr] == NULL || [name cStr][0] == '\0') {
    return NO;
  }
  hw_wifi_network_t n;
  [network getWiFiNetwork:&n];
  BOOL ok;
  @synchronized(self) {
    ok = hw_wifi_connect(_wifi, &n, password == nil ? NULL : [password cStr]);
  }
  return ok;
}

- (BOOL)leave {
  BOOL ok;
  @synchronized(self) {
    ok = hw_wifi_disconnect(_wifi);
  }
  return ok;
}

- (NXArray *)addresses {
  NXArray *addresses = [NXArray array];
  net_addr_family_t families[] = {net_addr_family_v4, net_addr_family_v6};
  for (size_t i = 0; i < sizeof(families) / sizeof(families[0]); i++) {
    net_addr_t addr;
    char buf[64];
    BOOL found;
    @synchronized(self) {
      found = hw_wifi_get_address(_wifi, families[i], &addr);
    }
    if (found && net_addr_to_string(&addr, buf, sizeof(buf)) > 0) {
      [addresses appendObject:[NXString stringWithCString:buf]];
    }
  }
  return addresses;
}

- (BOOL)startAccessPointWithName:(NXString *)name password:(NXString *)password {
  size_t length = name == nil ? 0 : strlen([name cStr]);
  size_t password_length = password == nil ? 0 : strlen([password cStr]);
  if (length == 0 || length > HW_WIFI_SSID_MAX_LENGTH ||
      (password != nil && (password_length < 8 || password_length > 63))) {
    return NO;
  }
  hw_wifi_auth_t auth = password == nil ? hw_wifi_auth_open : hw_wifi_auth_wpa2_aes;
  // Its lock, which delivers its events, and then the hardware's, so the radio's
  // handle doesn't change while the run loop polls it, or an event's delivered
  @synchronized(self) {
    if (_accessPoint) {
      return NO;
    }
    @synchronized(NXApplicationHardwareLock()) {
      // The radio's one handle, so the client's released first, and put back if the
      // access point can't start
      hw_wifi_deinit(_wifi);
      hw_wifi_t *ap = hw_wifi_init_accesspoint([_country cStr], [name cStr],
                                               password == nil ? NULL : [password cStr], auth);
      if (ap == NULL) {
        [self replaceWiFi:hw_wifi_init_client([_country cStr])];
        return NO;
      }
      _accessPoint = YES;
      [self replaceWiFi:ap];
    }
  }
  return YES;
}

- (BOOL)stopAccessPoint {
  @synchronized(self) {
    if (!_accessPoint) {
      return NO;
    }
    @synchronized(NXApplicationHardwareLock()) {
      hw_wifi_deinit(_wifi);
      _accessPoint = NO;
      [self replaceWiFi:hw_wifi_init_client([_country cStr])];
    }
  }
  return YES;
}

- (BOOL)isAccessPoint {
  BOOL accessPoint;
  @synchronized(self) {
    accessPoint = _accessPoint;
  }
  return accessPoint;
}

- (BOOL)isAttached {
  BOOL attached;
  @synchronized(self) {
    attached = _device != NULL;
  }
  return attached;
}

- (NXString *)description {
  return [NXString stringWithFormat:@"<NXNetworkInterface %@>", _country];
}

@end

@implementation NXNetworkInterface (Private)

- (id)initWithWiFi:(hw_wifi_t *)wifi country:(NXString *)country {
  self = [super init];
  if (self != nil) {
    _dispatch = [[NXEventDispatch alloc] init];
    if (_dispatch == nil) {
      [self release];
      return nil;
    }
    _wifi = wifi;
    _country = [country retain];
  }
  return self;
}

// A new handle for the radio, once the old one's released, whose events go to the
// application if it's attached. Under its lock.
- (void)replaceWiFi:(hw_wifi_t *)wifi {
  if (_device != NULL) {
    hid_deregister(_hid, _device);
    _device = NULL;
  }
  _wifi = wifi;
  if (_hid != NULL && _wifi != NULL) {
    _device = hid_register_wifi(_hid, _wifi, NULL);
  }
}

// picofuse's Wi-Fi HID device, which reports its events
- (BOOL)attachToHID:(hid_t *)hid {
  BOOL attached;
  @synchronized(self) {
    _hid = hid;
    if (_device == NULL && _wifi != NULL) {
      _device = hid_register_wifi(hid, _wifi, NULL);
    }
    attached = _device != NULL;
    if (!attached) {
      _hid = NULL;
    }
  }
  return attached;
}

- (void)detachFromHID:(hid_t *)hid {
  @synchronized(self) {
    if (_device != NULL) {
      hid_deregister(hid, _device);
      _device = NULL;
    }
    _hid = NULL;
  }
}

- (BOOL)ownsEvent:(hid_event_t *)event {
  BOOL owns;
  @synchronized(self) {
    owns = _device != NULL && event->device == _device;
  }
  return owns;
}

// Events go to the target, if there is one, while it's attached, and only those of
// its handle now: one of a handle it had, whose HID device was since reused, isn't.
// Its target's taken under its lock, and the message is sent outside it, so the
// target can attach or detach sources; detaching waits for it - see
// NXEventDispatch.
- (void)handleEvent:(hid_event_t *)event {
  NXNetworkEvent *e;
  id target;
  SEL selector;
  id previous;
  @synchronized(self) {
    if (_device == NULL || event->device != _device || !hid_event_current(event) ||
        _target == nil) {
      return;
    }
    e = [NXNetworkEvent eventWithHIDEvent:event source:self];
    if (e == nil) {
      return;
    }
    target = [_target retain];
    selector = _selector;
    previous = [_dispatch enter];
  }
  void (*imp)(void) = (void (*)(void))objc_msg_lookup(target, selector);
  ((void (*)(id, SEL, id))imp)(target, selector, e);
  [target release];
  [_dispatch leave:previous];
}

- (void)waitForMessages {
  [_dispatch wait];
}

@end
