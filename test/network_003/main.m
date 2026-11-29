// NXNetworkTime: one at a time, which can be made again once it's released; a target
// which takes one object; and, attached, the time from time.cloudflare.com, by its
// name, as an NXNetworkEventTime, without the run loop waiting. Detaching it from
// another thread while its message is being sent waits for the message; detaching it
// from its own message doesn't wait for itself. Where there's no network, as on a
// Pico which hasn't joined one, or no reply, it says so and stops.
#include <Network/Network.h>
#include <test/test.h>

#define WAIT_MS 10000

@interface Listener : NXObject <NXApplicationDelegate> {
@public
  NXNetworkTime *time;
  NXDate *date;
  BOOL fromItself;            // the second run: it detaches it from its message
  volatile BOOL sent;         // the first run's message has finished
  volatile BOOL waited;       // the other thread's detach returned after it had
}
@end

@implementation Listener

- (void)dealloc {
  [date release];
  [super dealloc];
}

- (void)event {
}

- (void)time:(NXNetworkEvent *)event {
  test_assert([event source] == time && [event type] == NXNetworkEventTime);
  test_assert([event date] != nil && [event network] == nil);
  @synchronized(self) {
    if (date == nil) {
      date = [[event date] retain];
    }
  }
  NXApplication *application = [NXApplication sharedApplication];
  if (fromItself) {
    [application detachEventSource:time]; // doesn't wait for itself
    test_assert(![time isAttached]);
    [application terminateWithStatus:0];
    return;
  }
  // Another thread detaches it while this is still being sent, which it waits for
  test_assert([NXThread run:@selector(detach) target:self]);
  [NXThread sleepForDuration:200 * NXMillisecond];
  sent = YES;
}

- (void)detach {
  [[NXApplication sharedApplication] detachEventSource:time];
  waited = sent;
  [[NXApplication sharedApplication] terminateWithStatus:0];
}

- (void)timeout:(NXTimer *)timer {
  (void)timer;
  [[NXApplication sharedApplication] terminateWithStatus:2];
}

- (void)applicationDidStart:(NXApplication *)application watchdogReset:(BOOL)reset {
  (void)reset;
  test_assert([application attachEventSource:time]);
  test_assert([time isAttached]);
  test_assert([[NXTimer timerWithInterval:WAIT_MS * NXMillisecond
                                  repeats:NO
                                   target:self
                                 selector:@selector(timeout:)] schedule]);
}

@end

test_main(0) {
  NXAutoreleasePool *pool = [[NXAutoreleasePool alloc] init];

  // One at a time, until it's released
  NXAutoreleasePool *inner = [[NXAutoreleasePool alloc] init];
  NXNetworkTime *first = [NXNetworkTime defaultTime];
  test_assert(first != nil && [first host] == nil && [first interval] == NXHour);
  test_assert([NXNetworkTime timeWithHost:@"pool.ntp.org" interval:0] == nil);
  test_assert(![first isAttached]);
  [inner release];
  test_assert([NXNetworkTime timeWithHost:@"pool.ntp.org" interval:-NXSecond] == nil);
  test_assert([NXNetworkTime timeWithHost:@"" interval:0] == nil);

  NXNetworkTime *time = [NXNetworkTime timeWithHost:@"time.cloudflare.com" interval:NXMinute];
  test_assert(time != nil && [[time host] isEqual:@"time.cloudflare.com"]);
  test_assert([time interval] == NXMinute);

  // A target needs a method which takes one object; nil is none
  Listener *listener = [[Listener new] autorelease];
  listener->time = time;
  test_assert(![time setTarget:listener selector:@selector(event)]);
  test_assert([time setTarget:nil selector:NULL]);
  test_assert([time setTarget:listener selector:@selector(time:)]);

#if defined(SYSTEM_NAME_PICO)
  sys_printf("[network_003] no network on a Pico without a join, skipping\n");
#else
  NXApplication *application = [NXApplication sharedApplication];
  [application setDelegate:listener];
  int status = [application run];
  [application detachEventSource:time];
  test_assert(![time isAttached]);
  [application setDelegate:nil];
  if (status == 2) {
    sys_printf("[network_003] no reply - no network, skipping\n");
  } else {
    test_assert(status == 0 && listener->date != nil);
    sys_printf("[network_003] %s\n", [[listener->date description] cStr]);
    test_assert([listener->date seconds] > 1704067200);
    test_assert(listener->waited); // detaching waited for the message

    // Again, detached from its own message, which doesn't wait for itself
    listener->fromItself = YES;
    [application setDelegate:listener];
    test_assert([application run] == 0);
    test_assert(![time isAttached]);
    [application setDelegate:nil];
  }
#endif
  test_assert([time setTarget:nil selector:NULL]);
  [pool release];
}
