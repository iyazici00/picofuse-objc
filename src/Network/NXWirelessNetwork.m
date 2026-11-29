#include "NXNetwork+Private.h"
#include <string.h>

@implementation NXWirelessNetwork

+ (NXWirelessNetwork *)networkWithName:(NXString *)name {
  size_t length = name == nil ? 0 : strlen([name cStr]);
  if (length == 0 || length > HW_WIFI_SSID_MAX_LENGTH) {
    return nil;
  }
  NXWirelessNetwork *network = [[[self alloc] init] autorelease];
  if (network != nil) {
    network->_ssid = [name copy];
  }
  return network;
}

- (void)dealloc {
  [_ssid release];
  [super dealloc];
}

- (NXString *)name {
  return _ssid;
}

- (NXString *)bssid {
  static const uint8_t zero[6] = {0};
  if (memcmp(_bssid, zero, sizeof(zero)) == 0) {
    return nil;
  }
  return [NXString stringWithFormat:@"%02x:%02x:%02x:%02x:%02x:%02x", _bssid[0], _bssid[1],
                                    _bssid[2], _bssid[3], _bssid[4], _bssid[5]];
}

- (NXWirelessSecurity)security {
  return _security;
}

- (uint8_t)channel {
  return _channel;
}

- (int16_t)rssi {
  return _rssi;
}

- (NXString *)description {
  return [NXString stringWithFormat:@"<NXWirelessNetwork %@ channel=%u rssi=%d>", _ssid,
                                    (unsigned)_channel, (int)_rssi];
}

@end

@implementation NXWirelessNetwork (Private)

+ (NXWirelessNetwork *)networkWithWiFiNetwork:(const hw_wifi_network_t *)network {
  NXWirelessNetwork *n = [[[self alloc] init] autorelease];
  if (n != nil) {
    char ssid[HW_WIFI_SSID_MAX_LENGTH + 1];
    memcpy(ssid, network->ssid, HW_WIFI_SSID_MAX_LENGTH);
    ssid[HW_WIFI_SSID_MAX_LENGTH] = '\0';
    n->_ssid = [[NXString alloc] initWithCString:ssid];
    memcpy(n->_bssid, network->bssid, sizeof(n->_bssid));
    n->_security = (NXWirelessSecurity)network->auth;
    n->_channel = network->channel;
    n->_rssi = network->rssi;
  }
  return n;
}

- (void)getWiFiNetwork:(hw_wifi_network_t *)network {
  memset(network, 0, sizeof(*network));
  const char *ssid = _ssid == nil ? NULL : [_ssid cStr];
  size_t length = ssid == NULL ? 0 : strlen(ssid);
  memcpy(network->ssid, ssid, length > HW_WIFI_SSID_MAX_LENGTH ? HW_WIFI_SSID_MAX_LENGTH : length);
  memcpy(network->bssid, _bssid, sizeof(_bssid));
  network->auth = (hw_wifi_auth_t)_security;
  network->channel = _channel;
  network->rssi = _rssi;
}

@end
