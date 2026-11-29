// NXLight: the board's own LED, a pin which is on or off, and one driven by PWM, read
// back by a pulled-up input wired to it, such as GP2 to GP3 on a Pico or GPIO17 to
// GPIO27 on a Raspberry Pi, and a blink while the application runs. Where there's no
// GPIO, as on a Mac or in a container, there are no pins, and Linux has a board LED
// only as root.
#include <Application/Application.h>
#include <picofuse/hw.h>
#include <test/test.h>

#if defined(SYSTEM_NAME_PICO)
#define OUTPUT_PIN 2
#define INPUT_PIN 3
#define RGB_PIN 6 // and 7 and 8, a Pimoroni Pico Display Pack's LED
#else
#define OUTPUT_PIN 17
#define INPUT_PIN 27
#define RGB_PIN 12 // and 13 and 14
#endif

// The run loop polls picofuse's hardware, which blinks lights, once it's told to, as
// NXApplicationMain does
@interface NXApplication (Main)
- (void)setHardware:(BOOL)hardware;
@end

// How long a blink's on and off are, and how long it runs
#define BLINK_MS 50
#define RUN_MS 600

@interface Blinker : NXObject <NXApplicationDelegate> {
@public
  NXLight *board;
  NXLight *pin;
  hw_gpio_t *input; // wired to the pin, or NULL
  BOOL last;
  unsigned flips;
  unsigned samples;
  unsigned lit; // samples which are high once it's dimmed to zero
}
@end

@implementation Blinker
- (void)sample:(NXTimer *)timer {
  BOOL level = hw_gpio_get(input);
  if (samples > 0 && level != last) {
    flips++;
  }
  last = level;
  samples++;
  if (samples == RUN_MS / 10) {
    // Dimming to zero stops the blink, so it stays off
    [pin setBrightness:0];
  } else if (samples > RUN_MS / 10 && level) {
    lit++;
  }
  if (samples == RUN_MS / 10 + 20) {
    [timer invalidate];
    [[NXApplication sharedApplication] terminateWithStatus:0];
  }
}
- (void)done:(NXTimer *)timer {
  (void)timer;
  [[NXApplication sharedApplication] terminateWithStatus:0];
}
- (void)applicationDidStart:(NXApplication *)application watchdogReset:(BOOL)reset {
  (void)reset;
  if (board != nil) {
    test_assert([board blinkWithInterval:BLINK_MS * NXMillisecond repeats:YES]);
  }
  if (input != NULL) {
    test_assert([pin blinkWithInterval:BLINK_MS * NXMillisecond repeats:YES]);
    test_assert([[NXTimer timerWithInterval:10 * NXMillisecond
                                    repeats:YES
                                     target:self
                                   selector:@selector(sample:)] schedule]);
    return;
  }
  if (board == nil) {
    [application terminateWithStatus:0];
    return;
  }
  test_assert([[NXTimer timerWithInterval:RUN_MS * NXMillisecond
                                  repeats:NO
                                   target:self
                                 selector:@selector(done:)] schedule]);
}
@end

// Lights which are made in a pool of their own, and retained, so releasing one
// deallocates it, and releases its pin
#define OWNED(expression)                                                              \
  ({                                                                                   \
    NXAutoreleasePool *_pool = [[NXAutoreleasePool alloc] init];                       \
    NXLight *_light = [(expression) retain];                                           \
    [_pool release];                                                                   \
    _light;                                                                            \
  })

// YES if the input reads a level, every time, as PWM toggles within a period otherwise
static BOOL reads(hw_gpio_t *input, BOOL level) {
  for (int i = 0; i < 20; i++) {
    sys_sleep_ms(1);
    if ((BOOL)hw_gpio_get(input) != level) {
      return NO;
    }
  }
  return YES;
}

test_main(0) {
  hw_init(); // as NXApplicationMain does
  NXAutoreleasePool *pool = [[NXAutoreleasePool alloc] init];
  Blinker *blinker = [Blinker new];

  // Lights which can't be made
  test_assert([NXLight neopixelWithPin:OUTPUT_PIN count:0] == nil);
  test_assert([NXLight deviceWithName:nil] == nil);
  test_assert([NXLight deviceWithName:@"nothing"] == nil);
  test_assert([NXLight rgbWithRedPin:RGB_PIN greenPin:RGB_PIN bluePin:RGB_PIN + 1
                            inverted:NO] == nil);

#if defined(SYSTEM_NAME_PICO)
  // A PWM light on the RGB LED's green pin, which shares a PWM slice with its red: an
  // RGB LED can't have the pin, and failing doesn't stop the light, which keeps
  // toggling. Its level's read from SIO's input register, GPIO_IN, which is at the same
  // address on an RP2040 and an RP2350.
  {
    NXLight *green = OWNED([NXLight pwmWithPin:RGB_PIN + 1]);
    test_assert(green != nil);
    [green setBrightness:0.5f];
    test_assert([NXLight rgbWithRedPin:RGB_PIN greenPin:RGB_PIN + 1 bluePin:RGB_PIN + 2
                              inverted:YES] == nil);
    volatile const uint32_t *gpio_in = (volatile const uint32_t *)0xd0000004u;
    BOOL high = NO, low = NO;
    for (int i = 0; i < 20000 && !(high && low); i++) {
      BOOL level = ((*gpio_in >> (RGB_PIN + 1)) & 1u) != 0;
      high = high || level;
      low = low || !level;
    }
    test_assert(high && low);
    [green release];
  }
#endif

  // An RGB LED on three PWM pins, where they can be, which is a Pimoroni Pico Display
  // Pack's on a Pico: red, green and blue, dimmed, and white, and its pins are free
  // again once it's released
  NXLight *rgb = OWNED([NXLight rgbWithRedPin:RGB_PIN greenPin:RGB_PIN + 1
                                      bluePin:RGB_PIN + 2 inverted:YES]);
  sys_printf("[application_008] %s RGB LED\n", rgb != nil ? "an" : "no");
#if defined(SYSTEM_NAME_PICO)
  test_assert(rgb != nil && [rgb count] == 1);
#endif
  if (rgb != nil) {
    test_assert([NXLight pwmWithPin:RGB_PIN] == nil); // its pin's in use
    NXArray *colors = [NXArray arrayWithObjects:[NXColor redColor], [NXColor greenColor],
                                                [NXColor blueColor], nil];
    for (NXColor *color in colors) {
      [rgb setColor:color];
      sys_sleep_ms(150);
    }
    [rgb setBrightness:0.2f];
    sys_sleep_ms(150);
    [rgb setBoolValue:YES];
    sys_sleep_ms(150);
    [rgb clear];
    [rgb release];
    NXLight *again = [NXLight pwmWithPin:RGB_PIN];
    test_assert(again != nil);
  }

  // The board's own LED, where there's one
  NXLight *board = [NXLight default];
  sys_printf("[application_008] %s board LED\n", board != nil ? "a" : "no");
  if (board != nil) {
    test_assert([board count] >= 1);
    [board setBoolValue:YES];
    [board setBrightness:0.5f];
    [board setColor:[NXColor redColor]];
    [board setColor:nil];
    [board setBoolValue:YES atIndex:0];
    [board setBoolValue:YES atIndex:[board count]]; // out of range, so nothing
    test_assert(![board blinkWithInterval:0 repeats:YES]);
    test_assert(![board blinkWithInterval:NXMillisecond repeats:YES atIndex:[board count]]);
    [board clear];
    blinker->board = board;
  }

  // A pin which is on or off, read back if it's wired
  NXLight *pin = OWNED([NXLight binaryWithPin:OUTPUT_PIN]);
  sys_printf("[application_008] %s GPIO\n", pin != nil ? "with" : "without");
  hw_gpio_t *input = pin == nil ? NULL : hw_gpio_init(0, INPUT_PIN, hw_gpio_pullup);
  BOOL wired = NO;
  if (pin != nil) {
    test_assert([pin count] == 1);
    test_assert(input != NULL);
    [pin setBoolValue:NO];
    wired = reads(input, NO);
    sys_printf("[application_008] the pin %s wired to the input\n", wired ? "is" : "isn't");
  }
  if (wired) {
    [pin setBoolValue:YES];
    test_assert(reads(input, YES));
    [pin clear];
    test_assert(reads(input, NO));

    // A color is a brightness, so white is on and clear is off
    [pin setColor:[NXColor whiteColor]];
    test_assert(reads(input, YES));
    [pin setColor:[NXColor clearColor]];
    test_assert(reads(input, NO));
    [pin setBrightness:1];
    test_assert(reads(input, YES));
    [pin setBrightness:0];
    test_assert(reads(input, NO));

    // Once it's released, its pin can be driven by PWM, if it can be
    [pin release];
    pin = OWNED([NXLight pwmWithPin:OUTPUT_PIN]);
    sys_printf("[application_008] %s PWM\n", pin != nil ? "with" : "without");
    if (pin != nil) {
      [pin setBrightness:1];
      test_assert(reads(input, YES));
      [pin setBrightness:0];
      test_assert(reads(input, NO));
      [pin release];
    }

    // The pin again, which blinks while the application runs
    pin = OWNED([NXLight binaryWithPin:OUTPUT_PIN]);
    test_assert(pin != nil);
    blinker->pin = pin;
    blinker->input = input;
  }

  NXApplication *application = [NXApplication sharedApplication];
  [application setDelegate:blinker];
  [application setHardware:YES];
  test_assert([application run] == 0);
  [application setHardware:NO];
  if (wired) {
    // About RUN_MS / BLINK_MS flips, of which half is plenty
    sys_printf("[application_008] %u flips in %u samples, %u lit once dimmed\n",
               blinker->flips, blinker->samples, blinker->lit);
    test_assert(blinker->flips >= RUN_MS / BLINK_MS / 2);
    test_assert(blinker->lit == 0);
  }

  [application setDelegate:nil];
  [pin release];
  if (input != NULL) {
    hw_gpio_deinit(input);
  }
  [blinker release];
  [pool release];
  hw_exit();
}
