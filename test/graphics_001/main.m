// NXDisplay and NXGraphicsContext, on a hidden SDL window where there's SDL: the first
// draw is all of it, what's drawn reads back, with blending on and off, and a part marked
// from a timer is drawn as that part, while it's attached to the application, whose
// delegate then detaches it, which deallocates it, as the application had the last
// reference. Where there's no SDL, as on a Pico, it's only the context outside a draw.
#include <Graphics/Graphics.h>
#include <picofuse/dev/sdl.h>
#include <test/test.h>

#define WIDTH 64
#define HEIGHT 48

@interface Painter : NXObject <NXApplicationDelegate, NXDisplayDelegate> {
@public
  NXDisplay *display;
  int draws;
}
@end

@implementation Painter

- (void)display:(NXDisplay *)d drawRect:(NXRect)rect inContext:(NXGraphicsContext *)context {
  test_assert(d == display && [d isAttached]);
  test_assert([context size].width == WIDTH && [context size].height == HEIGHT);
  draws++;
  if (draws == 1) {
    // All of it, first
    test_assert(rect.origin.x == 0 && rect.origin.y == 0);
    test_assert(rect.size.width == WIDTH && rect.size.height == HEIGHT);
    [context fillWithColor:[NXColor whiteColor]];
    [context fillRect:NXMakeRect(10, 10, 20, 10) withColor:[NXColor redColor]];
    [context drawLineFrom:NXMakePoint(0, 40) to:NXMakePoint(63, 40)
                withColor:[NXColor blackColor]];
    [context setColor:[NXColor greenColor] atPoint:NXMakePoint(1, 1)];
    test_assert([[context colorAtPoint:NXMakePoint(15, 15)] isEqual:[NXColor redColor]]);
    test_assert([[context colorAtPoint:NXMakePoint(30, 40)] isEqual:[NXColor blackColor]]);
    test_assert([[context colorAtPoint:NXMakePoint(1, 1)] isEqual:[NXColor greenColor]]);
    test_assert([[context colorAtPoint:NXMakePoint(50, 5)] isEqual:[NXColor whiteColor]]);
    test_assert([context colorAtPoint:NXMakePoint(WIDTH, 0)] == nil);
    test_assert([context colorAtPoint:NXMakePoint(-1, 0)] == nil);

    // Half blue blends onto white, unless blending's off, when it's blue
    NXColor *half = [[NXColor blueColor] colorWithOpacity:0.5f];
    test_assert([context blending]);
    [context setColor:half atPoint:NXMakePoint(40, 5)];
    NXColor *blended = [context colorAtPoint:NXMakePoint(40, 5)];
    test_assert([blended blue] > 0.99f && [blended red] > 0.4f && [blended red] < 0.6f);
    [context setBlending:NO];
    test_assert(![context blending]);
    [context setColor:half atPoint:NXMakePoint(41, 5)];
    NXColor *set = [context colorAtPoint:NXMakePoint(41, 5)];
    test_assert([set blue] > 0.99f && [set red] < 0.01f);
    return;
  }

  // Then only the part which was marked, with blending on again
  test_assert([context blending]);
  test_assert(rect.origin.x == 5 && rect.origin.y == 6);
  test_assert(rect.size.width == 7 && rect.size.height == 8);
  [context fillRect:rect withColor:[NXColor blueColor]];

  // Detached from its own draw, which releases it, and it's deallocated once the draw
  // is done, rather than waiting for itself
  NXApplication *application = [NXApplication sharedApplication];
  [application detachDisplay:d];
  test_assert(![d isAttached]);
  display = nil;
  [application terminateWithStatus:0];
}

- (void)mark:(NXTimer *)timer {
  (void)timer;
  test_assert(draws == 1);
  [display setNeedsDisplayInRect:NXMakeRect(5, 6, 7, 8)];
}

- (void)applicationDidStart:(NXApplication *)application watchdogReset:(BOOL)reset {
  (void)application;
  (void)reset;
  test_assert([display isAttached]);
  test_assert([[NXTimer timerWithInterval:50 * NXMillisecond
                                  repeats:NO
                                   target:self
                                 selector:@selector(mark:)] schedule]);
}

@end

test_main(0) {
  NXAutoreleasePool *pool = [[NXAutoreleasePool alloc] init];
  NXApplication *application = [NXApplication sharedApplication];

  // A context draws nothing, and reads nothing, outside a draw
  NXGraphicsContext *context = [[NXGraphicsContext new] autorelease];
  test_assert([context size].width == 0 && [context colorAtPoint:NXMakePoint(0, 0)] == nil);
  [context fillWithColor:[NXColor redColor]];
  test_assert([[NXDisplay alloc] initWithDisplay:NULL] == nil);
  test_assert(![application attachDisplay:nil]);

  NXDisplay *display = [[NXDisplay alloc]
      initWithDisplay:dev_sdl_init("graphics_001", (pix_size_t){.w = WIDTH, .h = HEIGHT},
                                   PIX_FMT_RGB888, dev_sdl_hidden)];
  sys_printf("[graphics_001] %s SDL\n", display != nil ? "with" : "without");
  if (display == nil) {
    [pool release];
    return;
  }
  test_assert([display size].width == WIDTH && [display size].height == HEIGHT);
  test_assert(![display isAttached] && [display display] != NULL);

  Painter *painter = [[Painter new] autorelease];
  painter->display = display;
  [display setDelegate:painter];
  test_assert([display delegate] == painter);
  [display setInterval:10 * NXMillisecond];
  test_assert([application attachDisplay:display]);
  test_assert(![application attachDisplay:display]); // once
  [display release]; // the application's is the last reference

  [application setDelegate:painter];
  test_assert([application run] == 0);
  test_assert(painter->draws == 2 && painter->display == nil);
  [application setDelegate:nil];
  [pool release];
}
