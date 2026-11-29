// LinuxInput: on Linux, input events written into a named pipe, as a device sends
// them, are NXKeyEvents and NXMoveEvents for its target: Shift and A, and a finger
// pressed, moved and released. Anywhere else, it can't attach, so it's detached when
// the application runs.
#include <Application/Application.h>
#include <picofuse/hw.h>
#include <picofuse/sys.h>
#include <test/test.h>
#if defined(__linux__)
#include <fcntl.h>
#include <linux/input.h>
#include <stdio.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>
#endif

#define EVENTS 7 // four keys and three moves

@interface Toucher : NXObject <NXApplicationDelegate> {
@public
  NXArray *events;
  LinuxInput *input;
  int fd;
}
@end

@implementation Toucher

- (id)init {
  self = [super init];
  events = [NXArray new];
  fd = -1;
  return self;
}

- (void)dealloc {
  [events release];
  [super dealloc];
}

- (void)event {
}

- (void)input:(NXInputEvent *)event {
  test_assert([event source] == input);
  BOOL done;
  @synchronized(self) {
    [events appendObject:event];
    done = [events count] == EVENTS;
  }
  if (done) {
    [[NXApplication sharedApplication] terminateWithStatus:0];
  }
}

- (void)stop:(NXTimer *)timer {
  (void)timer;
  [[NXApplication sharedApplication] terminateWithStatus:1];
}

#if defined(__linux__)
static void send(int fd, const struct input_event *events, size_t count) {
  test_assert(write(fd, events, count * sizeof(events[0])) == (ssize_t)(count * sizeof(events[0])));
}

- (void)applicationDidStart:(NXApplication *)application watchdogReset:(BOOL)reset {
  (void)application;
  (void)reset;
  test_assert([input isAttached]);
  struct input_event e[] = {
      {.type = EV_KEY, .code = KEY_LEFTSHIFT, .value = 1},
      {.type = EV_KEY, .code = KEY_A, .value = 1},
      {.type = EV_KEY, .code = KEY_A, .value = 0},
      {.type = EV_KEY, .code = KEY_LEFTSHIFT, .value = 0},
      {.type = EV_SYN, .code = SYN_REPORT},
      {.type = EV_ABS, .code = ABS_MT_SLOT, .value = 0},
      {.type = EV_ABS, .code = ABS_MT_TRACKING_ID, .value = 1},
      {.type = EV_ABS, .code = ABS_MT_POSITION_X, .value = 100},
      {.type = EV_ABS, .code = ABS_MT_POSITION_Y, .value = 200},
      {.type = EV_SYN, .code = SYN_REPORT},
      {.type = EV_ABS, .code = ABS_MT_POSITION_X, .value = 110},
      {.type = EV_SYN, .code = SYN_REPORT},
      {.type = EV_ABS, .code = ABS_MT_TRACKING_ID, .value = -1},
      {.type = EV_SYN, .code = SYN_REPORT},
  };
  send(fd, e, sizeof(e) / sizeof(e[0]));
  test_assert([[NXTimer timerWithInterval:2000 * NXMillisecond
                                  repeats:NO
                                   target:self
                                 selector:@selector(stop:)] schedule]);
}
#else
- (void)applicationDidStart:(NXApplication *)application watchdogReset:(BOOL)reset {
  (void)reset;
  [application terminateWithStatus:0];
}
#endif

@end

test_main(0) {
  hw_init(); // as NXApplicationMain does
  NXAutoreleasePool *pool = [[NXAutoreleasePool alloc] init];
  Toucher *toucher = [[Toucher new] autorelease];

  // Inputs which can't be made
  test_assert([LinuxInput inputWithPath:nil target:toucher selector:@selector(input:)] == nil);
  test_assert([LinuxInput inputWithPath:@"/dev/input/event0" target:nil
                               selector:@selector(input:)] == nil);
  test_assert([LinuxInput inputWithPath:@"/dev/input/event0" target:toucher
                               selector:@selector(event)] == nil);

#if defined(__linux__)
  char path[64];
  snprintf(path, sizeof(path), "/tmp/picofuse_application_009_%d", (int)getpid());
  unlink(path);
  test_assert(mkfifo(path, 0600) == 0);
  toucher->input = [LinuxInput inputWithPath:[NXString stringWithCString:path]
                                      target:toucher
                                    selector:@selector(input:)];
#else
  toucher->input = [LinuxInput inputWithPath:@"/dev/input/event0"
                                      target:toucher
                                    selector:@selector(input:)];
#endif
  test_assert(toucher->input != nil && ![toucher->input isAttached]);
  test_assert([[toucher->input path] isEqual:[toucher->input path]]);

  NXApplication *application = [NXApplication sharedApplication];
  test_assert([application attachEventSource:toucher->input]);
#if defined(__linux__)
  toucher->fd = open(path, O_RDWR | O_NONBLOCK); // the writer, once it's opened
  test_assert(toucher->fd >= 0);
#endif
  [application setDelegate:toucher];
  test_assert([application run] == 0);
  test_assert(![toucher->input isAttached]);

#if defined(__linux__)
  // Shift and A, with A shifted, then the finger
  NXArray *events = toucher->events;
  test_assert([events count] == EVENTS);
  NXKeyEvent *a = [events objectAtIndex:1];
  test_assert([[events objectAtIndex:0] keycode] == KEYCODE_LEFTSHIFT);
  test_assert([a isKindOfClass:[NXKeyEvent class]] && [a keycode] == KEYCODE_A && [a isPressed]);
  test_assert(([a modifiers] & NXKeyModifierShift) != 0);
  test_assert([[events objectAtIndex:2] isReleased]);
  test_assert([[events objectAtIndex:3] keycode] == KEYCODE_LEFTSHIFT);
  test_assert([[events objectAtIndex:3] isReleased]);
  NXMoveEvent *began = [events objectAtIndex:4];
  NXMoveEvent *moved = [events objectAtIndex:5];
  NXMoveEvent *ended = [events objectAtIndex:6];
  test_assert([began isKindOfClass:[NXMoveEvent class]] && [began phase] == NXMovePhaseBegan);
  test_assert([began point].x == 100 && [began point].y == 200 && [began slot] == 0);
  test_assert([moved phase] == NXMovePhaseMoved && [moved point].x == 110);
  test_assert([ended phase] == NXMovePhaseEnded && [ended point].x == 110);
  close(toucher->fd);
  unlink(path);
#else
  // It couldn't attach, so it was detached as the application started
  test_assert([toucher->events count] == 0);
  test_assert([application attachEventSource:toucher->input]);
  [application detachEventSource:toucher->input];
#endif
  [application setDelegate:nil];
  [pool release];
  hw_exit();
}
