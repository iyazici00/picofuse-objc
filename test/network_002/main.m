// NXNetworkInterface as an access point: the name and password it needs; started,
// when it has an address, and can't scan; stopped, when it scans again. Only on a
// Pico with Wi-Fi: on a Mac, there's no radio, and on Linux, it can't be one, so
// it's refused, and it scans as a client.
#include "../../src/Application/NXApplication+Private.h"
#include <Network/Network.h>
#include <picofuse/hw.h>
#include <test/test.h>

#define SCAN_MS 20000

@interface Scanner : NXObject <NXApplicationDelegate> {
@public
  NXNetworkInterface *wifi;
  BOOL done;
}
@end

@implementation Scanner

- (void)network:(NXNetworkEvent *)event {
  if ([event type] == NXNetworkEventScanDone) {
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
  test_assert([wifi scan]);
  test_assert([[NXTimer timerWithInterval:SCAN_MS * NXMillisecond
                                  repeats:NO
                                   target:self
                                 selector:@selector(timeout:)] schedule]);
}

@end

test_main(0) {
  hw_init();
  NXAutoreleasePool *pool = [[NXAutoreleasePool alloc] init];
  NXNetworkInterface *wifi = [NXNetworkInterface defaultInterface];
  sys_printf("[network_002] %s a radio\n", wifi != nil ? "with" : "without");
  if (wifi == nil) {
    [pool release];
    hw_exit();
    return;
  }

  // A name, and a password of 8 to 63 characters, or none
  test_assert(![wifi isAccessPoint]);
  test_assert(![wifi stopAccessPoint]);
  test_assert(![wifi startAccessPointWithName:nil password:nil]);
  test_assert(![wifi startAccessPointWithName:@"" password:nil]);
  test_assert(![wifi startAccessPointWithName:@"network_002" password:@"short"]);
  test_assert(![wifi isAccessPoint]);
#if !defined(SYSTEM_NAME_PICO)
  // Not on Linux: refused, and still a client, which scans
  test_assert(![wifi startAccessPointWithName:@"network_002" password:@"network_002"]);
  test_assert(![wifi isAccessPoint]);
#else
  // An access point, which has its own address, and can't scan or join
  test_assert([wifi startAccessPointWithName:@"network_002" password:@"network_002"]);
  test_assert([wifi isAccessPoint]);
  test_assert(![wifi startAccessPointWithName:@"network_002" password:nil]);
  test_assert(![wifi scan]);
  test_assert(![wifi joinNetwork:[NXWirelessNetwork networkWithName:@"home"] password:nil]);
  NXArray *addresses = [wifi addresses];
  test_assert([addresses count] > 0);
  sys_printf("[network_002] access point at %s\n", [[addresses objectAtIndex:0] cStr]);
  sys_sleep_ms(2000);

  // A client again, which scans
  test_assert([wifi stopAccessPoint]);
  test_assert(![wifi isAccessPoint]);
#endif
  Scanner *scanner = [[Scanner new] autorelease];
  scanner->wifi = wifi;
  test_assert([wifi setTarget:scanner selector:@selector(network:)]);
  NXApplication *application = [NXApplication sharedApplication];
  [application setHardware:YES];
  test_assert([application attachEventSource:wifi]);
  [application setDelegate:scanner];
  test_assert([application run] == 0);
  test_assert(scanner->done);
  [application detachEventSource:wifi];
  [application setHardware:NO];
  [application setDelegate:nil];
  [pool release];
  hw_exit();
}
