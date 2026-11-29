// Bounces a square around a display until it's interrupted: a window on a Mac or Linux,
// or the whole screen on Linux without a window system, or a Pimoroni Pico Display Pack
// on a board. Only the square's old and new places are drawn each time it moves.
#include <Graphics/Graphics.h>

#define SQUARE 24
#define STEP 3

@interface Bouncer : NXObject <NXApplicationDelegate, NXDisplayDelegate> {
@private
  NXDisplay *_display;
  NXRect _square;
  int16_t _dx, _dy;
}
@end

@implementation Bouncer

- (void)dealloc {
  [_display release];
  [super dealloc];
}

// The display for where it runs, which is all that's linked
+ (NXDisplay *)display {
#if defined(SYSTEM_NAME_PICO)
  return [PimoroniDisplayPack displayPack];
#else
  NXDisplay *display = [SDLDisplay displayWithTitle:@"bounce" size:NXMakeSize(320, 240)];
  return display != nil ? display : [DRMDisplay display];
#endif
}

- (void)applicationDidStart:(NXApplication *)application watchdogReset:(BOOL)reset {
  (void)reset;
  _display = [[[self class] display] retain];
  if (_display == nil || ![application attachDisplay:_display]) {
    NXLog(@"There's no display");
    [application terminateWithStatus:1];
    return;
  }
  [_display setDelegate:self];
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
  NXSize size = [_display size];
  [_display setNeedsDisplayInRect:_square];
  if (_square.origin.x + _dx < 0 || _square.origin.x + _dx + SQUARE > size.width) {
    _dx = (int16_t)-_dx;
  }
  if (_square.origin.y + _dy < 0 || _square.origin.y + _dy + SQUARE > size.height) {
    _dy = (int16_t)-_dy;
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

@end

int main(int argc, char *argv[]) {
  return NXApplicationMain(argc, argv, NXApplicationFeatureSignals | NXApplicationFeatureStdioUSB,
                           [Bouncer class]);
}
