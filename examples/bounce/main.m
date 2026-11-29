// Bounces a square around a display until it's interrupted: a window on a Mac or Linux,
// or the whole screen on Linux without a window system, or a Pimoroni Pico Display Pack
// on a board. Only the square's old and new places are drawn each time it moves, and on
// a Display Pack, its LED changes color each time the square bounces. In a window,
// clicking or dragging moves the square to the pointer, and it stays there until two
// seconds after it's let go, and Escape, or closing the window, quits. On Linux,
// --input names an input device, such as a touchscreen, which does the same,
// --rotate turns the screen, for one which is mounted turned, and --input-rotate
// turns the touchscreen, whose axes needn't run the screen's way.
#include <Graphics/Graphics.h>

#define SQUARE 24
#define STEP 3
#define REST_MS 2000 // how long it stays where it's let go

@interface Bouncer : NXObject <NXApplicationDelegate, NXDisplayDelegate> {
@private
  NXDisplay *_display;
  NXLight *_light; // the display's own, if it has one
  id _input;       // the window's keyboard and mouse, if it has them
  BOOL _held;      // the mouse button's pressed, so it follows the pointer
  uint64_t _rest;  // when it can bounce again, once it's let go
  size_t _bounces;
  NXRect _square;
  int16_t _dx, _dy;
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
                                   [NXArgument argumentWithName:@"input-rotate"
                                                          short:nil
                                                        default:[NXNumber numberWithUnsignedInt16:0]],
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
  return [PimoroniDisplayPack displayPack];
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
  _light = [[(PimoroniDisplayPack *)_display light] retain];
#else
  // A Linux input device, if it's named, or else the window's
  NXString *device = [[application flags] objectForKey:@"input"];
  if ([device length] > 0) {
    uint16_t turned =
        (uint16_t)[[[application flags] objectForKey:@"input-rotate"] unsignedInt32Value];
    _input = [[LinuxInput inputWithPath:device
                               rotation:turned
                                 target:self
                               selector:@selector(input:)] retain];
  } else if ([_display isKindOfClass:[SDLDisplay class]]) {
    _input = [[SDLInput inputWithTarget:self selector:@selector(input:)] retain];
  }
  if (_input != nil && ![application attachEventSource:_input]) {
    NXLog(@"Input %@ can't be read", device);
  }
#endif
  NXSize size = [_display size];
  _square = NXMakeRect(0, 0, SQUARE, SQUARE);
  _dx = STEP;
  _dy = STEP;
  NXLog(@"Bouncing on %ux%u, until it's interrupted", size.width, size.height);
  [[NXTimer timerWithInterval:20 * NXMillisecond
                      repeats:YES
                       target:self
                     selector:@selector(move:)] schedule];
}

// Moved, and turned back at the edges: where it was and where it is are drawn again
- (void)move:(NXTimer *)timer {
  (void)timer;
  if (_held || sys_timestamp_ms() < _rest) {
    return; // it's being moved, or resting where it was let go
  }
  NXSize size = [_display size];
  [_display setNeedsDisplayInRect:_square];
  BOOL bounced = NO;
  if (_square.origin.x + _dx < 0 || _square.origin.x + _dx + SQUARE > size.width) {
    _dx = (int16_t)-_dx;
    bounced = YES;
  }
  if (_square.origin.y + _dy < 0 || _square.origin.y + _dy + SQUARE > size.height) {
    _dy = (int16_t)-_dy;
    bounced = YES;
  }
  if (bounced && _light != nil) {
    NXArray *colors = [NXArray arrayWithObjects:[NXColor redColor], [NXColor greenColor],
                                                [NXColor blueColor], nil];
    [_light setColor:[[colors objectAtIndex:_bounces++ % [colors count]] colorWithOpacity:0.25f]];
  }
  _square.origin.x = (int16_t)(_square.origin.x + _dx);
  _square.origin.y = (int16_t)(_square.origin.y + _dy);
  [_display setNeedsDisplayInRect:_square];
}

- (void)display:(NXDisplay *)display drawRect:(NXRect)rect inContext:(NXGraphicsContext *)context {
  (void)display;
  [context fillRect:rect withColor:[NXColor colorWithHex:@"#203040"]];
  [context fillRect:_square withColor:[NXColor colorWithHex:@"#FF8000"]];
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
