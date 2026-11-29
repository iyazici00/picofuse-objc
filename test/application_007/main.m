// NXSerialPort and NXStreamSource. On a host, the port is a pseudo-terminal's, so
// what's written to the other end is read, with a message when it can be, and what the
// port writes arrives there. What's written before the port is attached is read too,
// and a second source for the port isn't attached. On a Pico, a UART's pins open and close, and RTT's standard
// input is detached when the application starts, as it doesn't say when it can be read.
// For posix_openpt() and friends from glibc, before anything is included
#if !defined(SYSTEM_NAME_PICO)
#define _GNU_SOURCE
#endif
#include <Application/Application.h>
#include <picofuse/hw.h>
#include <string.h>
#include <test/test.h>
#if !defined(SYSTEM_NAME_PICO)
#include <fcntl.h>
#include <poll.h>
#include <stdlib.h>
#include <unistd.h>
#endif

@interface Talker : NXObject <NXApplicationDelegate> {
@public
  NXSerialPort *port;
  NXStreamSource *source;
  NXStreamSource *twin; // the port's too, on a host
  int other; // the other end, on a host
  NXMutableString *heard;
}
@end

@implementation Talker
- (void)event {
}
- (void)readable:(NXStream *)stream {
  test_assert(stream == port);
  char bytes[64];
  size_t n = [stream readBytes:bytes length:sizeof(bytes) - 1];
  bytes[n] = '\0';
  @synchronized(self) {
    [heard appendCString:bytes];
    if ([heard isEqual:@"hello\n"]) {
#if !defined(SYSTEM_NAME_PICO)
      // Written to the other end, once the port's attached
      test_assert(write(other, "again\n", 6) == 6);
#endif
    } else if ([heard isEqual:@"hello\nagain\n"]) {
      [[NXApplication sharedApplication] terminateWithStatus:0];
    }
  }
}
- (void)applicationDidStart:(NXApplication *)application watchdogReset:(BOOL)reset {
  (void)reset;
#if defined(SYSTEM_NAME_PICO)
  test_assert(![source isAttached]);
  [application terminateWithStatus:0];
#else
  (void)application;
  test_assert([source isAttached]);
  test_assert(![twin isAttached]);
#endif
}
@end

test_main(0) {
  hw_init();
  NXAutoreleasePool *pool = [[NXAutoreleasePool alloc] init];
  Talker *talker = [Talker new];
  talker->heard = [[NXMutableString alloc] init];
  NXApplication *application = [NXApplication sharedApplication];

  // Ports which can't be made
  test_assert([NXSerialPort serialPortWithDevice:nil baudRate:9600] == nil);
  test_assert([NXSerialPort serialPortWithDevice:@"/dev/nothing" baudRate:9600] == nil);
  test_assert([NXSerialPort serialPortWithRx:3 tx:2 baudRate:9600] == nil); // not a UART's

  // Sources which can't be made
  NXStream *output = [NXStream standardOutput];
  test_assert([NXStreamSource sourceWithStream:nil target:talker readable:@selector(readable:)
                                      writable:NULL] == nil);
  test_assert([NXStreamSource sourceWithStream:output target:talker readable:NULL
                                      writable:NULL] == nil);
  test_assert([NXStreamSource sourceWithStream:output target:talker readable:@selector(event)
                                      writable:NULL] == nil);

#if defined(SYSTEM_NAME_PICO)
  // UART1, on GP5 and GP4, opens and closes, and its pins can be used again
  NXSerialPort *uart = [NXSerialPort serialPortWithRx:5 tx:4 baudRate:115200];
  test_assert(uart != nil);
  test_assert([uart writeString:@"hello"] == 5 && [uart flushWithTimeout:NXSecond]);
  [uart close];
  test_assert([uart isClosed]);
  uart = [NXSerialPort serialPortWithRx:5 tx:4 baudRate:115200];
  test_assert(uart != nil);
  [uart close];

  // RTT doesn't say when it can be read, so it's detached when the application starts
  talker->source = [[NXStreamSource sourceWithStream:[NXStream standardInput]
                                              target:talker
                                            readable:@selector(readable:)
                                            writable:NULL] retain];
  test_assert(talker->source != nil && [application attachEventSource:talker->source]);
  test_assert([NXSerialPort serialPortWithDevice:@"/dev/ttyUSB0" baudRate:9600] == nil);
#else
  // A pseudo-terminal, whose other end is the port's
  talker->other = posix_openpt(O_RDWR | O_NOCTTY);
  test_assert(talker->other >= 0 && grantpt(talker->other) == 0 && unlockpt(talker->other) == 0);
  NXString *path = [NXString stringWithCString:ptsname(talker->other)];
  talker->port = [[NXSerialPort serialPortWithDevice:path baudRate:115200] retain];
  test_assert(talker->port != nil);
  talker->source = [[NXStreamSource sourceWithStream:talker->port
                                              target:talker
                                            readable:@selector(readable:)
                                            writable:NULL] retain];
  test_assert(talker->source != nil && [talker->source stream] == talker->port);
  test_assert([application attachEventSource:talker->source]);

  // A second source for the port isn't attached when the application starts
  talker->twin = [[NXStreamSource sourceWithStream:talker->port
                                            target:talker
                                          readable:@selector(readable:)
                                          writable:NULL] retain];
  test_assert([application attachEventSource:talker->twin]);

  // Written to the other end before the application starts, which the port reads once
  // it's attached, though nothing more arrives
  test_assert(write(talker->other, "hello\n", 6) == 6);
#endif

  [application setDelegate:talker];
  test_assert([application run] == 0);

#if !defined(SYSTEM_NAME_PICO)
  // What the other end wrote was read, with a message
  test_assert([talker->heard isEqual:@"hello\nagain\n"]);
  test_assert(![talker->source isAttached]);

  // What the port writes arrives at the other end. It's flushed once that's read it, as
  // a host's flush waits until it has.
  test_assert([talker->port writeString:@"world\n"] == 6);
  char reply[16] = {0};
  struct pollfd fd = {.fd = talker->other, .events = POLLIN};
  size_t got = 0;
  while (got < 6 && poll(&fd, 1, 1000) > 0) {
    ssize_t n = read(talker->other, reply + got, sizeof(reply) - 1 - got);
    if (n <= 0) {
      break;
    }
    got += (size_t)n;
  }
  test_assert(got == 6 && strcmp(reply, "world\n") == 0);
  test_assert([talker->port flushWithTimeout:NXSecond]);

  [talker->source release];
  [talker->twin release];
  [talker->port close];
  test_assert([talker->port isClosed]);
  [talker->port release];
  close(talker->other);
#endif

#if defined(SYSTEM_NAME_PICO)
  [talker->source release];
#endif
  [application setDelegate:nil];
  [talker->heard release];
  [talker release];
  [pool release];
  hw_exit();
}
