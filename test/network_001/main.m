// NXWirelessNetwork, named; NXNetworkInterface's country codes, and the one radio.
// On a Mac, there's no radio, so it's nil. On a Pico with Wi-Fi, or Linux with
// NetworkManager, it's the radio, which a scan finds networks with, ending with
// NXNetworkEventScanDone.
#include "../../src/Application/NXApplication+Private.h"
#include <Network/Network.h>
#include <picofuse/hw.h>
#include <test/test.h>
#include <string.h>

#define SCAN_MS 20000

@interface Scanner : NXObject <NXApplicationDelegate> {
@public
  NXNetworkInterface *wifi;
  size_t found;
  BOOL done;
}
@end

@implementation Scanner

- (void)event {
}

- (void)network:(NXNetworkEvent *)event {
  test_assert([event source] == wifi);
  if ([event type] == NXNetworkEventScanned) {
    test_assert([event network] != nil && [[event network] name] != nil);
    sys_printf("[network_001] %s, channel %u, %d dBm\n", [[[event network] name] cStr],
               (unsigned)[[event network] channel], (int)[[event network] rssi]);
    @synchronized(self) {
      found++;
    }
  } else if ([event type] == NXNetworkEventScanDone) {
    test_assert([event network] == nil);
    @synchronized(self) {
      done = YES;
    }
    [[NXApplication sharedApplication] terminateWithStatus:0];
  }
}

- (void)timeout:(NXTimer *)timer {
  (void)timer;
  [[NXApplication sharedApplication] terminateWithStatus:1];
}

- (void)applicationDidStart:(NXApplication *)application watchdogReset:(BOOL)reset {
  (void)application;
  (void)reset;
  test_assert([wifi isAttached]);
  test_assert([wifi scan]);
  test_assert([[NXTimer timerWithInterval:SCAN_MS * NXMillisecond
                                  repeats:NO
                                   target:self
                                 selector:@selector(timeout:)] schedule]);
}

@end

test_main(0) {
  // The hardware, which starts the radio, as NXApplicationMain() would
  hw_init();
  NXAutoreleasePool *pool = [[NXAutoreleasePool alloc] init];

  // A network named to join, which has a name, and nothing a scan would have
  test_assert([NXWirelessNetwork networkWithName:nil] == nil);
  test_assert([NXWirelessNetwork networkWithName:@""] == nil);
  test_assert([NXWirelessNetwork networkWithName:@"123456789012345678901234567890123"] == nil);
  NXWirelessNetwork *named = [NXWirelessNetwork networkWithName:@"home"];
  test_assert(named != nil && strcmp([[named name] cStr], "home") == 0);
  test_assert([named bssid] == nil && [named channel] == 0 && [named rssi] == 0);
  test_assert([named security] == 0);
  NXWirelessNetwork *unnamed = [[NXWirelessNetwork new] autorelease];
  test_assert(unnamed != nil && [unnamed name] == nil);

  // A country is two letters
  test_assert([NXNetworkInterface defaultWithCountryCode:@"G"] == nil);
  test_assert([NXNetworkInterface defaultWithCountryCode:@"G1"] == nil);
  test_assert([NXNetworkInterface defaultWithCountryCode:@"GBR"] == nil);

  NXNetworkInterface *wifi = [NXNetworkInterface defaultInterface];
  sys_printf("[network_001] %s a radio\n", wifi != nil ? "with" : "without");
#if defined(__APPLE__)
  test_assert(wifi == nil); // the system manages Wi-Fi on a Mac
#endif
  if (wifi == nil) {
    [pool release];
    hw_exit();
    return;
  }

  // The one radio, for anywhere, which can't be another country's now
  test_assert([NXNetworkInterface defaultInterface] == wifi);
  test_assert([NXNetworkInterface defaultWithCountryCode:@"xx"] == wifi);
  test_assert([NXNetworkInterface defaultWithCountryCode:@"GB"] == nil);
  test_assert(strcmp([[wifi countryCode] cStr], "XX") == 0);
#if defined(SYSTEM_NAME_PICO)
  test_assert([[wifi addresses] count] == 0); // on Linux, it may have joined one already
#endif
  test_assert(![wifi joinNetwork:nil password:nil]);
  test_assert(![wifi joinNetwork:unnamed password:nil]); // with no name, not a crash

  // A scan, which finds networks, and ends
  Scanner *scanner = [[Scanner new] autorelease];
  scanner->wifi = wifi;
  test_assert(![wifi setTarget:scanner selector:@selector(event)]);
  test_assert([wifi setTarget:scanner selector:@selector(network:)]);
  // The run loop polls the hardware, which finds when a scan's done, as
  // NXApplicationMain() has it
  NXApplication *application = [NXApplication sharedApplication];
  [application setHardware:YES];
  test_assert([application attachEventSource:wifi]);
  [application setDelegate:scanner];
  test_assert([application run] == 0);
  sys_printf("[network_001] %u networks\n", (unsigned)scanner->found);
  test_assert(scanner->done);
  [application detachEventSource:wifi];
  test_assert(![wifi isAttached]);
  [application setHardware:NO];
  [application setDelegate:nil];
  [pool release];
  hw_exit();
}
