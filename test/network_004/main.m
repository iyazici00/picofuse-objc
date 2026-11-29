// NXNetworkResolver: the one resolver, which looks names up only while it's attached;
// a target which takes one object; and, attached, an address and localhost, which
// need no network, then example.com, and a name which isn't there, each as an event,
// without the run loop waiting. Without a network, as on a Pico which hasn't joined
// one, the last two are unresolved.
#include <Network/Network.h>
#include <string.h>
#include <test/test.h>

#define WAIT_MS 10000
#define LOOKUPS 4

@interface Listener : NXObject <NXApplicationDelegate> {
@public
  NXNetworkResolver *resolver;
  NXMap *results; // host to its event
}
@end

@implementation Listener

- (id)init {
  self = [super init];
  results = [NXMap new];
  return self;
}

- (void)dealloc {
  [results release];
  [super dealloc];
}

- (void)event {
}

- (void)resolved:(NXNetworkEvent *)event {
  test_assert([event source] == resolver && [event host] != nil);
  test_assert([event type] == NXNetworkEventResolved || [event type] == NXNetworkEventUnresolved);
  test_assert(([event type] == NXNetworkEventResolved) == ([[event addresses] count] > 0));
  sys_printf("[network_004] %s\n", [[event description] cStr]);
  BOOL done;
  @synchronized(self) {
    [results setObject:event forKey:[event host]];
    done = [results count] == LOOKUPS;
  }
  if (done) {
    [[NXApplication sharedApplication] terminateWithStatus:0];
  }
}

- (void)timeout:(NXTimer *)timer {
  (void)timer;
  [[NXApplication sharedApplication] terminateWithStatus:2];
}

- (void)applicationDidStart:(NXApplication *)application watchdogReset:(BOOL)reset {
  (void)reset;
  test_assert([application attachEventSource:resolver]);
  test_assert([resolver isAttached]);
  test_assert(![resolver lookupHost:nil]);
  test_assert([resolver lookupHost:@"10.1.2.3"]);
  test_assert([resolver lookupHost:@"localhost" IPv6:YES]);
  test_assert([resolver lookupHost:@"example.com"]);
  test_assert([resolver lookupHost:@"picofuse-test.invalid"]);
  test_assert([[NXTimer timerWithInterval:WAIT_MS * NXMillisecond
                                  repeats:NO
                                   target:self
                                 selector:@selector(timeout:)] schedule]);
}

@end

static NXNetworkEvent *result(Listener *listener, NXString *host) {
  return [listener->results objectForKey:host];
}

test_main(0) {
  NXAutoreleasePool *pool = [[NXAutoreleasePool alloc] init];

  // The one resolver, which only looks up while it's attached
  NXNetworkResolver *resolver = [NXNetworkResolver sharedResolver];
  test_assert(resolver != nil && [NXNetworkResolver sharedResolver] == resolver);
  test_assert(![resolver isAttached]);
  test_assert(![resolver lookupHost:@"example.com"]);

  // A target needs a method which takes one object; nil is none
  Listener *listener = [[Listener new] autorelease];
  listener->resolver = resolver;
  test_assert(![resolver setTarget:listener selector:@selector(event)]);
  test_assert([resolver setTarget:nil selector:NULL]);
  test_assert([resolver setTarget:listener selector:@selector(resolved:)]);

  NXApplication *application = [NXApplication sharedApplication];
  [application setDelegate:listener];
  test_assert([application run] == 0);
  [application detachEventSource:resolver];
  test_assert(![resolver isAttached] && ![resolver lookupHost:@"10.1.2.3"]);
  [application setDelegate:nil];

  // Those which need no network
  NXNetworkEvent *literal = result(listener, @"10.1.2.3");
  test_assert(literal != nil && [literal type] == NXNetworkEventResolved);
  test_assert([[literal addresses] count] == 1);
  [[literal addresses] removeAllObjects]; // a copy, so the event's unchanged
  test_assert([[literal addresses] count] == 1);
  test_assert(strcmp([[[literal addresses] objectAtIndex:0] cStr], "10.1.2.3") == 0);
  NXNetworkEvent *local = result(listener, @"localhost");
  test_assert(local != nil && [local type] == NXNetworkEventResolved);
  test_assert(strcmp([[[local addresses] objectAtIndex:0] cStr],
                     "0000:0000:0000:0000:0000:0000:0000:0001") == 0);

  // Those which do: a name which isn't there is never resolved, and example.com is
  // where there's a network
  NXNetworkEvent *invalid = result(listener, @"picofuse-test.invalid");
  test_assert(invalid != nil && [invalid type] == NXNetworkEventUnresolved);
  test_assert([[invalid addresses] count] == 0);
  NXNetworkEvent *example = result(listener, @"example.com");
  test_assert(example != nil);
#if !defined(SYSTEM_NAME_PICO)
  if ([example type] != NXNetworkEventResolved) {
    sys_printf("[network_004] example.com unresolved - no network?\n");
  }
#endif
  test_assert([resolver setTarget:nil selector:NULL]);
  [pool release];
}
