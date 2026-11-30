// Bounces a square around a display until it's interrupted, the one it's built for
// (BOUNCE_DISPLAY in CMake, or make): a window on a Mac or Linux (sdl), the whole
// screen on Linux without a window system (drm), a Pimoroni Presto at 480x480 and
// 200 MHz, whose touchscreen drags it (presto), or a Pimoroni Pico Display Pack
// (displaypack). Only the square's old and new places are drawn each time it moves, and
// on a Display Pack, its LED changes color each time the square bounces. In a window,
// clicking or dragging moves the square to the pointer, and it stays there until two
// seconds after it's let go, and Escape, or closing the window, quits. On Linux,
// --input names an input device, such as a touchscreen or a mouse, which does the
// same, and which it has to itself, and --rotate turns the screen, for one which is
// mounted turned, which a mouse's pointer moves over the way it's seen, at
// --pointer-speed. A mouse's pointer is shown where it hovers. A touchscreen isn't
// turned with it, as on a Raspberry Pi's DSI display, whose points are the picture's.
// It runs a worker on every core, so it's moved, dragged and drawn at once, and the
// watchdog, where there's one, resets it if the run loop stops.
#include <Devices/Devices.h>

#define SQUARE 24
#define SPEED 0.15f  // pixels a millisecond, across and down
#define TICK_MS 5     // how often it's moved, by the time since it last was
#define MAX_MS 100    // the most time a move is for, so it can't pass an edge and back
#define REST_MS 2000 // how long it stays where it's let go
#define CURSOR 6      // a mouse's pointer, where it hovers

@interface Bouncer : NXObject <NXApplicationDelegate, NXDisplayDelegate> {
@private
  NXDisplay *_display;
  NXLight *_light; // the display's own, if it has one
  id _input;       // a Linux input device, if one's named
  BOOL _held;      // the mouse button's pressed, so it follows the pointer
  BOOL _hovering;  // a mouse's pointer is shown, at _cursor
  NXRect _cursor;
  uint64_t _rest;  // when it can bounce again, once it's let go
  size_t _bounces;
  NXRect _square;
  float _x, _y;     // where it is, to a fraction of a pixel
  float _vx, _vy;   // which way it's going, in pixels a millisecond
  uint64_t _moved;  // when it was last moved
}
@end

@implementation Bouncer

+ (NXArray *)commandLineFlags {
  return [NXArray arrayWithObjects:[NXArgument argumentWithName:@"input"
                                                          short:@"i"
                                                        default:@""],
                                   [NXArgument argumentWithName:@"rotate"
                                                          short:@"r"
                                                        default:[NXNumber numberWithUnsignedInt16:0]],
                                   [NXArgument argumentWithName:@"pointer-speed"
                                                          short:nil
                                                        default:[NXNumber numberWithFloat32:1]],
                                   nil];
}

- (void)dealloc {
  [_input release];
  [_light release];
  [_display release];
  [super dealloc];
}

// What to check when the display it's built for can't be had
#if BOUNCE_DISPLAY_SDL
#define NO_DISPLAY                                                                     \
  "Can't open a window with SDL: picofuse may be built without SDL3, which needs "     \
  "SDL3 installed when it's built, or SDL couldn't start, as without a window system"
#elif BOUNCE_DISPLAY_DRM
#define NO_DISPLAY                                                                     \
  "Can't open the screen with DRM: it needs a /dev/dri/card device it can open, as "   \
  "root or in the video group, which no window system is using"
#elif BOUNCE_DISPLAY_PRESTO
#define NO_DISPLAY "Can't start the Presto's display: is this a Pimoroni Presto?"
#elif BOUNCE_DISPLAY_DISPLAYPACK
#define NO_DISPLAY "Can't find a Pimoroni Pico Display Pack: is one fitted?"
#endif

// The display it's built for, which is all that's linked, with its own keyboard and
// mouse, or touchscreen, if it has them, sent to the target
+ (NXDisplay *)displayWithRotation:(uint16_t)rotation target:(id)target {
#if BOUNCE_DISPLAY_SDL
  (void)rotation;
  SDLWindow *window = [SDLWindow windowWithTitle:@"bounce" size:NXMakeSize(320, 240)];
  [window setTarget:target selector:@selector(input:)];
  return window;
#elif BOUNCE_DISPLAY_DRM
  (void)target;
  return [DRMDisplay displayWithDevice:nil rotation:rotation];
#elif BOUNCE_DISPLAY_PRESTO
  (void)rotation;
  PimoroniPresto *presto = [PimoroniPresto prestoWithSize:480
                                                 rotation:0
                                                    clock:PimoroniPrestoClock200MHz];
  [presto setTarget:target selector:@selector(input:)];
  return presto;
#elif BOUNCE_DISPLAY_DISPLAYPACK
  (void)rotation;
  (void)target;
  return [PimoroniDisplayPack displayPack];
#else
#error "BOUNCE_DISPLAY isn't sdl, drm, presto or displaypack"
#endif
}

- (void)applicationDidStart:(NXApplication *)application watchdogReset:(BOOL)reset {
  (void)reset;
  uint16_t rotation = (uint16_t)[[[application flags] objectForKey:@"rotate"] unsignedInt32Value];
  _display = [[[self class] displayWithRotation:rotation target:self] retain];
  if (_display == nil) {
    NXLog(@"%s", NO_DISPLAY);
    [application terminateWithStatus:1];
    return;
  }
  if (![application attachDisplay:_display]) {
    NXLog(@"Can't attach the display to the application");
    [application terminateWithStatus:1];
    return;
  }
  [_display setDelegate:self];
#if BOUNCE_DISPLAY_DISPLAYPACK
  _light = [[(PimoroniDisplayPack *)_display light] retain];
#elif !defined(SYSTEM_NAME_PICO)
  // A Linux input device, if it's named, as well as the window's
  NXString *device = [[application flags] objectForKey:@"input"];
  if ([device length] > 0) {
    LinuxInput *input = [LinuxInput inputWithPath:device target:self selector:@selector(input:)];
    [input setPointerSize:[_display size] rotation:rotation];
    [input setPointerSpeed:[[[application flags] objectForKey:@"pointer-speed"] float32Value]];
    [input setExclusive:YES];
    _input = [input retain];
    if (_input == nil || ![application attachEventSource:_input]) {
      NXLog(@"Input %@ can't be read", device);
    }
  }
#endif
  NXSize size = [_display size];
  // Somewhere, going some way, so it doesn't start on the same path each time
  _square = NXMakeRect((int16_t)(NXRandUnsignedInt32() % (uint32_t)(size.width - SQUARE)),
                       (int16_t)(NXRandUnsignedInt32() % (uint32_t)(size.height - SQUARE)),
                       SQUARE, SQUARE);
  _x = _square.origin.x;
  _y = _square.origin.y;
  _vx = (NXRandUnsignedInt32() & 1u) ? SPEED : -SPEED;
  _vy = (NXRandUnsignedInt32() & 1u) ? SPEED : -SPEED;
  _moved = sys_timestamp_ms();
  NXLog(@"Bouncing on %ux%u, until it's interrupted", size.width, size.height);
  [[NXTimer timerWithInterval:TICK_MS * NXMillisecond
                      repeats:YES
                       target:self
                     selector:@selector(move:)] schedule];
}

// A position moved on, and turned back from the edges, from 0 to limit
static BOOL _bounce(float *position, float *velocity, float limit) {
  if (*position < 0) {
    *position = -*position;
  } else if (*position > limit) {
    *position = 2 * limit - *position;
  } else {
    return NO;
  }
  *velocity = -*velocity;
  return YES;
}

// Moved for the time since it last was, so it moves as smoothly as the display can
// show it, however often that is, and turned back at the edges: where it was and
// where it is are drawn again once it's moved a pixel
// It's moved, dragged and drawn on any of the workers, so where it is is changed and
// read under its lock, and drawn again, and its light changed, outside it.
- (void)move:(NXTimer *)timer {
  (void)timer;
  NXSize size = [_display size];
  NXRect was, is;
  BOOL bounced;
  size_t bounces;
  @synchronized(self) {
    uint64_t now = sys_timestamp_ms();
    float ms = (float)(now - _moved > MAX_MS ? MAX_MS : now - _moved);
    _moved = now;
    if (_held || now < _rest) {
      return; // it's being moved, or resting where it was let go
    }
    _x += _vx * ms;
    _y += _vy * ms;
    bounced = _bounce(&_x, &_vx, (float)(size.width - SQUARE));
    bounced = _bounce(&_y, &_vy, (float)(size.height - SQUARE)) || bounced;
    bounces = bounced ? _bounces++ : 0;
    was = _square;
    _square.origin = NXMakePoint((int16_t)_x, (int16_t)_y);
    is = _square;
  }
  if (bounced && _light != nil) {
    NXArray *colors = [NXArray arrayWithObjects:[NXColor redColor], [NXColor greenColor],
                                                [NXColor blueColor], nil];
    [_light setColor:[[colors objectAtIndex:bounces % [colors count]] colorWithOpacity:0.25f]];
  }
  if (is.origin.x != was.origin.x || is.origin.y != was.origin.y) {
    [_display setNeedsDisplayInRect:was];
    [_display setNeedsDisplayInRect:is];
  }
}

- (void)display:(NXDisplay *)display drawRect:(NXRect)rect inContext:(NXGraphicsContext *)context {
  (void)display;
  NXRect square, cursor;
  BOOL hovering;
  @synchronized(self) {
    square = _square;
    cursor = _cursor;
    hovering = _hovering;
  }
  [context fillRect:rect withColor:[NXColor colorWithHex:@"#203040"]];
  [context fillRect:square withColor:[NXColor colorWithHex:@"#FF8000"]];
  if (hovering) {
    [context fillRect:cursor withColor:[NXColor whiteColor]];
  }
}

// A click or drag puts the square under the pointer, where it stays while the button's
// held, and for a while after, and Escape quits
- (void)input:(NXInputEvent *)event {
  if ([event isKindOfClass:[NXKeyEvent class]]) {
    NXKeyEvent *key = (NXKeyEvent *)event;
    if ([key keycode] == KEYCODE_ESC && [key isPressed]) {
      [[NXApplication sharedApplication] terminateWithStatus:0];
    }
    return;
  }
  // A hover moves the pointer, which is shown, and nothing else
  if ([event isKindOfClass:[NXMoveEvent class]] &&
      [(NXMoveEvent *)event phase] == NXMovePhaseHover) {
    NXPoint point = [(NXMoveEvent *)event point];
    NXRect was, is;
    BOOL hovered;
    @synchronized(self) {
      was = _cursor;
      hovered = _hovering;
      _cursor = NXMakeRect((int16_t)(point.x - CURSOR / 2), (int16_t)(point.y - CURSOR / 2),
                           CURSOR, CURSOR);
      _hovering = YES;
      is = _cursor;
    }
    if (hovered) {
      [_display setNeedsDisplayInRect:was];
    }
    [_display setNeedsDisplayInRect:is];
    return;
  }
  // Dragged by the first finger, or a mouse, which is slot 0: a second finger's
  // ignored, so lifting it doesn't let go
  if ([event isKindOfClass:[NXMoveEvent class]] && [(NXMoveEvent *)event slot] == 0) {
    NXMoveEvent *move = (NXMoveEvent *)event;
    NXSize size = [_display size];
    NXPoint point = [move point];
    int16_t x = (int16_t)(point.x - SQUARE / 2), y = (int16_t)(point.y - SQUARE / 2);
    x = x < 0 ? 0 : x + SQUARE > size.width ? (int16_t)(size.width - SQUARE) : x;
    y = y < 0 ? 0 : y + SQUARE > size.height ? (int16_t)(size.height - SQUARE) : y;
    NXRect was, is;
    @synchronized(self) {
      _held = [move phase] != NXMovePhaseEnded;
      if (!_held) {
        _rest = sys_timestamp_ms() + REST_MS;
      }
      was = _square;
      _square.origin = NXMakePoint(x, y);
      _x = x;
      _y = y;
      is = _square;
    }
    [_display setNeedsDisplayInRect:was];
    [_display setNeedsDisplayInRect:is];
  }
}

// Its LED off, rather than however it was
- (void)applicationWillTerminate:(NXApplication *)application signal:(int)signal {
  (void)application;
  (void)signal;
  [_light clear];
}

@end

int main(int argc, char *argv[]) {
  return NXApplicationMain(argc, argv,
                           NXApplicationFeatureMulticore | NXApplicationFeatureWatchdog |
                               NXApplicationFeatureSignals | NXApplicationFeatureStdioUSB,
                           [Bouncer class]);
}
