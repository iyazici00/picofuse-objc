#pragma once
#include <Network/Network.h>
#include <picofuse/hid.h>
#include <picofuse/hw.h>

@interface NXWirelessNetwork (Private)
// A network as picofuse describes it, from a scan or a connection
+ (NXWirelessNetwork *)networkWithWiFiNetwork:(const hw_wifi_network_t *)network;
// It as picofuse describes it, to join
- (void)getWiFiNetwork:(hw_wifi_network_t *)network;
@end

@interface NXNetworkEvent (Private)
// An event for a HID Wi-Fi event, from a source
+ (NXNetworkEvent *)eventWithHIDEvent:(const hid_event_t *)event source:(id)source;
// An event for a host an NXNetworkResolver looked up: resolved if it has addresses
+ (NXNetworkEvent *)eventWithHost:(NXString *)host
                         addresses:(NXArray *)addresses
                            source:(id)source;
// An event for the time an NXNetworkTime got
+ (NXNetworkEvent *)eventWithDate:(NXDate *)date source:(id)source;
@end
