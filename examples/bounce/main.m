// Bounces a square around a display until it's interrupted: a window on a Mac or Linux,
// or the whole screen on Linux without a window system, or on a board, a Pimoroni
// Presto, at 480x480 and 200 MHz, whose touchscreen drags it, or else a Pimoroni
// Pico Display Pack. Only the square's old and new places are drawn each time it moves, and on
// a Display Pack, its LED changes color each time the square bounces. In a window,
// clicking or dragging moves the square to the pointer, and it stays there until two
// seconds after it's let go, and Escape, or closing the window, quits. On Linux,
// --input names an input device, such as a touchscreen or a mouse, which does the
// same, and which it has to itself, and --rotate turns the screen, for one which is
// mounted turned, which a mouse's pointer moves over the way it's seen, at
// --pointer-speed. A mouse's pointer is shown where it hovers. A touchscreen isn't
// turned with it, as on a Raspberry Pi's DSI display, whose points are the picture's.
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
  id _input;       // the window's keyboard and mouse, if it has them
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

// The display for where it runs, which is all that's linked: a window, or else the
// whole screen, turned
+ (NXDisplay *)displayWithRotation:(uint16_t)rotation {
#if defined(SYSTEM_NAME_PICO)
  (void)rotation;
  NXDisplay *presto = [PimoroniPresto prestoWithSize:480 rotation:0 clock:PimoroniPrestoClock200MHz];
  return presto != nil ? presto : [PimoroniDisplayPack displayPack];
#else
  NXDisplay *display = [SDLDisplay displayWithTitle:@"bounce" size:NXMakeSize(320, 240)];
  return display != nil ? display : [DRMDisplay displayWithDevice:nil rotation:rotation];
#endif
}

- (void)applicationDidStart:(NXApplication *)application watchdogReset:(BOOL)reset {
  (void)reset;
  uint16_t rotation = (uint16_t)[[[application flags] objectForKey:@"rotate"] unsignedInt32Value];
  _display = [[[self class] displayWithRotation:rotation] retain];
  if (_display == nil || ![application attachDisplay:_display]) {
    NXLog(@"There's no display");
    [application terminateWithStatus:1];
    return;
  }
  [_display setDelegate:self];
#if defined(SYSTEM_NAME_PICO)
  if ([_display isKindOfClass:[PimoroniDisplayPack class]]) {
    _light = [[(PimoroniDisplayPack *)_display light] retain];
  } else if ([_display isKindOfClass:[PimoroniPresto class]]) {
    // A Presto's touchscreen, which drags it like a mouse
    _input = [[(PimoroniPresto *)_display touchWithTarget:self selector:@selector(input:)] retain];
    if (_input != nil && ![application attachEventSource:_input]) {
      NXLog(@"The touchscreen can't be read");
    }
  }
#else
  // A Linux input device, if it's named, or else the window's
  NXString *device = [[application flags] objectForKey:@"input"];
  if ([device length] > 0) {
    LinuxInput *input = [LinuxInput inputWithPath:device target:self selector:@selector(input:)];
    [input setPointerSize:[_display size] rotation:rotation];
    [input setPointerSpeed:[[[application flags] objectForKey:@"pointer-speed"] float32Value]];
    [input setExclusive:YES];
    _input = [input retain];
  } else if ([_display isKindOfClass:[SDLDisplay class]]) {
    _input = [[SDLInput inputWithTarget:self selector:@selector(input:)] retain];
  }
  if (([device length] > 0 && _input == nil) ||
      (_input != nil && ![application attachEventSource:_input])) {
    NXLog(@"Input %@ can't be read", [device length] > 0 ? device : @"from the window");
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
- (void)move:(NXTimer *)timer {
  (void)timer;
  uint64_t now = sys_timestamp_ms();
  float ms = (float)(now - _moved > MAX_MS ? MAX_MS : now - _moved);
  _moved = now;
  if (_held || now < _rest) {
    return; // it's being moved, or resting where it was let go
  }
  NXSize size = [_display size];
  _x += _vx * ms;
  _y += _vy * ms;
  BOOL bounced = _bounce(&_x, &_vx, (float)(size.width - SQUARE));
  bounced = _bounce(&_y, &_vy, (float)(size.height - SQUARE)) || bounced;
  if (bounced && _light != nil) {
    NXArray *colors = [NXArray arrayWithObjects:[NXColor redColor], [NXColor greenColor],
                                                [NXColor blueColor], nil];
    [_light setColor:[[colors objectAtIndex:_bounces++ % [colors count]] colorWithOpacity:0.25f]];
  }
  NXPoint origin = NXMakePoint((int16_t)_x, (int16_t)_y);
  if (origin.x != _square.origin.x || origin.y != _square.origin.y) {
    [_display setNeedsDisplayInRect:_square];
    _square.origin = origin;
    [_display setNeedsDisplayInRect:_square];
  }
}

- (void)display:(NXDisplay *)display drawRect:(NXRect)rect inContext:(NXGraphicsContext *)context {
  (void)display;
  [context fillRect:rect withColor:[NXColor colorWithHex:@"#203040"]];
  [context fillRect:_square withColor:[NXColor colorWithHex:@"#FF8000"]];
  if (_hovering) {
    [context fillRect:_cursor withColor:[NXColor whiteColor]];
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
    if (_hovering) {
      [_display setNeedsDisplayInRect:_cursor];
    }
    _cursor = NXMakeRect((int16_t)(point.x - CURSOR / 2), (int16_t)(point.y - CURSOR / 2), CURSOR,
                         CURSOR);
    _hovering = YES;
    [_display setNeedsDisplayInRect:_cursor];
    return;
  }
  if ([event isKindOfClass:[NXMoveEvent class]]) {
    NXMoveEvent *move = (NXMoveEvent *)event;
    _held = [move phase] != NXMovePhaseEnded;
    if (!_held) {
      _rest = sys_timestamp_ms() + REST_MS;
    }
    NXSize size = [_display size];
    NXPoint point = [move point];
    int16_t x = (int16_t)(point.x - SQUARE / 2), y = (int16_t)(point.y - SQUARE / 2);
    x = x < 0 ? 0 : x + SQUARE > size.width ? (int16_t)(size.width - SQUARE) : x;
    y = y < 0 ? 0 : y + SQUARE > size.height ? (int16_t)(size.height - SQUARE) : y;
    [_display setNeedsDisplayInRect:_square];
    _square.origin = NXMakePoint(x, y);
    _x = x;
    _y = y;
    [_display setNeedsDisplayInRect:_square];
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
  return NXApplicationMain(argc, argv, NXApplicationFeatureSignals | NXApplicationFeatureStdioUSB,
                           [Bouncer class]);
}
