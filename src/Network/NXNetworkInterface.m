#include "../Application/NXEventSource+Private.h"
#include "NXMethod+Private.h"
#include "NXNetwork+Private.h"
#include <picofuse/net.h>
#include <runtime/gcc/runtime.h>
#include <string.h>

@interface NXNetworkInterface (Private) <NXEventSourcePrivate>
- (id)initWithWiFi:(hw_wifi_t *)wifi country:(NXString *)country;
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
      hw_wifi_t *wifi = hw_wifi_init_client(upper);
      if (wifi != NULL) {
        default_interface = [[NXNetworkInterface alloc] initWithWiFi:wifi country:country];
        if (default_interface == nil) {
          hw_wifi_deinit(wifi);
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

- (BOOL)scan {
  return hw_wifi_scan(_wifi);
}

- (BOOL)joinNetwork:(NXWirelessNetwork *)network password:(NXString *)password {
  NXString *name = [network name];
  if (name == nil || [name cStr] == NULL || [name cStr][0] == '\0') {
    return NO;
  }
  hw_wifi_network_t n;
  [network getWiFiNetwork:&n];
  return hw_wifi_connect(_wifi, &n, password == nil ? NULL : [password cStr]);
}

- (BOOL)leave {
  return hw_wifi_disconnect(_wifi);
}

- (NXArray *)addresses {
  NXArray *addresses = [NXArray array];
  net_addr_family_t families[] = {net_addr_family_v4, net_addr_family_v6};
  for (size_t i = 0; i < sizeof(families) / sizeof(families[0]); i++) {
    net_addr_t addr;
    char buf[64];
    if (hw_wifi_get_address(_wifi, families[i], &addr) &&
        net_addr_to_string(&addr, buf, sizeof(buf)) > 0) {
      [addresses appendObject:[NXString stringWithCString:buf]];
    }
  }
  return addresses;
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
    _wifi = wifi;
    _country = [country retain];
  }
  return self;
}

// picofuse's Wi-Fi HID device, which reports its events
- (BOOL)attachToHID:(hid_t *)hid {
  BOOL attached;
  @synchronized(self) {
    if (_device == NULL) {
      _device = hid_register_wifi(hid, _wifi, NULL);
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

// Events go to the target, if there is one, and it's still attached, as it may have
// been detached since the application found it was
- (void)handleEvent:(hid_event_t *)event {
  if (![self ownsEvent:event]) {
    return;
  }
  id target;
  SEL selector;
  @synchronized(self) {
    target = [_target retain];
    selector = _selector;
  }
  NXNetworkEvent *e = target == nil ? nil : [NXNetworkEvent eventWithHIDEvent:event source:self];
  if (e != nil) {
    void (*imp)(void) = (void (*)(void))objc_msg_lookup(target, selector);
    ((void (*)(id, SEL, id))imp)(target, selector, e);
  }
  [target release];
}

@end
