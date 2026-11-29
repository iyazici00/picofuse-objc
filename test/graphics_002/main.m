// SDLInput, on a hidden SDL window where there's SDL: keys, with Shift, and the left
// mouse button pressed, dragged and released, pushed onto SDL's queue, are NXKeyEvents
// and NXMoveEvents for its target, with a hover after, and quitting terminates the
// application with status 0. Then an input replaced on its first key, while its next key and a quit are queued,
// which neither the replacement gets: its device's slot is the old one's. Where there's
// no SDL, as on a Pico, it's only inputs which can't be made.
#define SDL_MAIN_HANDLED // so SDL doesn't rename main
#include <Graphics/Graphics.h>
#include <picofuse/dev/sdl.h>
#include <test/test.h>
#if !defined(SYSTEM_NAME_PICO)
#include <SDL.h>
#endif

@interface Listener : NXObject <NXApplicationDelegate> {
@public
  NXArray *events;
  SDLInput *input;
}
@end

@implementation Listener

- (id)init {
  self = [super init];
  events = [NXArray new];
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
  @synchronized(self) {
    [events appendObject:event];
  }
}

#if !defined(SYSTEM_NAME_PICO)
static void push(SDL_Event event) {
  test_assert(SDL_PushEvent(&event) == 1);
}

static void key(Uint32 type, SDL_Scancode scancode) {
  SDL_Event event = {.type = type};
  event.key.keysym.scancode = scancode;
  push(event);
}

static void button(Uint32 type, Sint32 x, Sint32 y) {
  SDL_Event event = {.type = type};
  event.button.button = SDL_BUTTON_LEFT;
  event.button.x = x;
  event.button.y = y;
  push(event);
}

- (void)applicationDidStart:(NXApplication *)application watchdogReset:(BOOL)reset {
  (void)application;
  (void)reset;
  test_assert([input isAttached]);
  SDL_PumpEvents();
  SDL_FlushEvents(SDL_FIRSTEVENT, SDL_LASTEVENT); // the window's own
  key(SDL_KEYDOWN, SDL_SCANCODE_LSHIFT);
  key(SDL_KEYDOWN, SDL_SCANCODE_A);
  key(SDL_KEYUP, SDL_SCANCODE_A);
  key(SDL_KEYUP, SDL_SCANCODE_LSHIFT);
  button(SDL_MOUSEBUTTONDOWN, 3, 4);
  SDL_Event motion = {.type = SDL_MOUSEMOTION};
  motion.motion.state = SDL_BUTTON_LMASK;
  motion.motion.x = 5;
  motion.motion.y = 6;
  push(motion);
  button(SDL_MOUSEBUTTONUP, 5, 6);
  SDL_Event hover = {.type = SDL_MOUSEMOTION};
  hover.motion.x = 7;
  hover.motion.y = 8;
  push(hover); // with nothing pressed
  SDL_Event quit = {.type = SDL_QUIT};
  push(quit);
}
#endif

@end

// Replaces its input with another on the first key, while more are queued
@interface Replacer : NXObject <NXApplicationDelegate> {
@public
  SDLInput *first;
  SDLInput *second;
  int firsts;
  int seconds;
}
@end

@implementation Replacer

- (void)input:(NXInputEvent *)event {
  if ([event source] == second) {
    seconds++;
    return;
  }
  test_assert([event source] == first);
  if (firsts++ == 0) {
    NXApplication *application = [NXApplication sharedApplication];
    [application detachEventSource:first];
    second = [[SDLInput inputWithTarget:self selector:@selector(input:)] retain];
    test_assert([application attachEventSource:second] && [second isAttached]);
  }
}

- (void)stop:(NXTimer *)timer {
  (void)timer;
  [[NXApplication sharedApplication] terminateWithStatus:7];
}

#if !defined(SYSTEM_NAME_PICO)
- (void)applicationDidStart:(NXApplication *)application watchdogReset:(BOOL)reset {
  (void)application;
  (void)reset;
  SDL_PumpEvents();
  SDL_FlushEvents(SDL_FIRSTEVENT, SDL_LASTEVENT);
  key(SDL_KEYDOWN, SDL_SCANCODE_A);
  key(SDL_KEYDOWN, SDL_SCANCODE_B);
  SDL_Event quit = {.type = SDL_QUIT};
  push(quit);
  test_assert([[NXTimer timerWithInterval:300 * NXMillisecond
                                  repeats:NO
                                   target:self
                                 selector:@selector(stop:)] schedule]);
}
#endif

- (void)dealloc {
  [second release];
  [super dealloc];
}

@end

test_main(0) {
  NXAutoreleasePool *pool = [[NXAutoreleasePool alloc] init];
  Listener *listener = [[Listener new] autorelease];
  test_assert([SDLInput inputWithTarget:nil selector:@selector(input:)] == nil);
  test_assert([SDLInput inputWithTarget:listener selector:@selector(event)] == nil);
  listener->input = [SDLInput inputWithTarget:listener selector:@selector(input:)];
  test_assert(listener->input != nil && ![listener->input isAttached]);

  // SDL starts with a display
  NXDisplay *display = [[[NXDisplay alloc]
      initWithDisplay:dev_sdl_init("graphics_002", (pix_size_t){.w = 32, .h = 32},
                                   PIX_FMT_RGB888, dev_sdl_hidden)] autorelease];
  sys_printf("[graphics_002] %s SDL\n", display != nil ? "with" : "without");
  if (display == nil) {
    [pool release];
    return;
  }

  NXApplication *application = [NXApplication sharedApplication];
  test_assert([application attachEventSource:listener->input]);
  // There's one SDL keyboard and mouse: a second attached after the first can't start,
  // so it's detached when the application runs
  SDLInput *another = [SDLInput inputWithTarget:listener selector:@selector(input:)];
  test_assert([application attachEventSource:another]);
  [application setDelegate:listener];
  test_assert([application run] == 0); // quitting
  test_assert(![listener->input isAttached] && ![another isAttached]);
  test_assert([application attachEventSource:another]); // as it was detached

  // Shift and A, with A shifted, then the mouse
  NXArray *events = listener->events;
  sys_printf("[graphics_002] %u events\n", (unsigned)[events count]);
  test_assert([events count] == 8);
  NXKeyEvent *shift = [events objectAtIndex:0];
  NXKeyEvent *a = [events objectAtIndex:1];
  NXKeyEvent *up = [events objectAtIndex:2];
  test_assert([shift isKindOfClass:[NXKeyEvent class]] && [shift keycode] == KEYCODE_LEFTSHIFT);
  test_assert([a keycode] == KEYCODE_A && [a isPressed] && ![a isRepeat]);
  test_assert(([a modifiers] & NXKeyModifierShift) != 0);
  test_assert([up keycode] == KEYCODE_A && [up isReleased] && ![up isPressed]);
  test_assert([[events objectAtIndex:3] isReleased]);
  test_assert(([[events objectAtIndex:3] modifiers] & NXKeyModifierShift) == 0);
  NXMoveEvent *began = [events objectAtIndex:4];
  NXMoveEvent *moved = [events objectAtIndex:5];
  NXMoveEvent *ended = [events objectAtIndex:6];
  NXMoveEvent *hovered = [events objectAtIndex:7];
  test_assert([hovered phase] == NXMovePhaseHover);
  test_assert([hovered point].x == 7 && [hovered point].y == 8);
  test_assert([began isKindOfClass:[NXMoveEvent class]] && [began phase] == NXMovePhaseBegan);
  test_assert([began point].x == 3 && [began point].y == 4 && [began slot] == 0);
  test_assert([moved phase] == NXMovePhaseMoved && [moved point].x == 5 && [moved point].y == 6);
  test_assert([ended phase] == NXMovePhaseEnded);

  [application detachEventSource:another];
  [application detachEventSource:listener->input];

  // Replaced on its first key: the next key and the quit were queued for the first
  // input's device, so the second, which has its slot, gets neither, and it runs until
  // it's stopped
  Replacer *replacer = [[Replacer new] autorelease];
  replacer->first = [SDLInput inputWithTarget:replacer selector:@selector(input:)];
  test_assert([application attachEventSource:replacer->first]);
  [application setDelegate:replacer];
  test_assert([application run] == 7);
  sys_printf("[graphics_002] %d for the first, %d for the second\n", replacer->firsts,
             replacer->seconds);
  test_assert(replacer->firsts == 1 && replacer->seconds == 0);
  [application detachEventSource:replacer->second];
  [application setDelegate:nil];
  [pool release];
}
