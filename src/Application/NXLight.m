#include "NXLight+Private.h"
#include <Application/Application.h>
#include <picofuse/hw.h>

// An RGB LED's PWM period: 1 kHz, which doesn't flicker
#define NXLIGHT_RGB_PERIOD_NS 1000000u

///////////////////////////////////////////////////////////////////////////////
// PRIVATE METHODS

// A brightness from 0 to 1, clamped, as picofuse's percentage
static float percent(float brightness) {
  if (!(brightness > 0)) { // and NaN
    return 0;
  }
  return brightness >= 1 ? 100.0f : brightness * 100.0f;
}

// An interval in whole milliseconds, rounded up, or 0 if it isn't more than zero
static uint32_t milliseconds(NXDuration interval) {
  if (interval <= 0) {
    return 0;
  }
  NXDuration ms = (interval - 1) / NXMillisecond + 1;
  return ms > UINT32_MAX ? UINT32_MAX : (uint32_t)ms;
}

// Releases the PWMs, then their pins, which can be NULL
static void release_pins(hw_gpio_t *const gpio[3], hw_pwm_t *const pwm[3]) {
  for (int i = 0; i < 3; i++) {
    hw_pwm_deinit(pwm[i]);
    hw_gpio_deinit(gpio[i]);
  }
}

@interface NXLight (Made)
+ (NXLight *)lightWithLED:(hw_led_t *)led
                    gpios:(hw_gpio_t *const[3])gpio
                     pwms:(hw_pwm_t *const[3])pwm
                    count:(uint8_t)count;
@end

@implementation NXLight

///////////////////////////////////////////////////////////////////////////////
// LIFECYCLE

+ (NXLight *)default {
  uint8_t count = 0;
  hw_led_gpio_default(NULL, &count);
  return [self lightWithLED:hw_led_init_default() gpios:NULL pwms:NULL count:count];
}

+ (NXLight *)binaryWithPin:(uint8_t)pin {
  hw_gpio_t *gpio = hw_gpio_init(0, pin, hw_gpio_output);
  if (gpio == NULL) {
    return nil;
  }
  return [self lightWithLED:hw_led_init_gpio(gpio)
                       gpios:(hw_gpio_t *[3]){gpio}
                        pwms:NULL
                       count:1];
}

+ (NXLight *)pwmWithPin:(uint8_t)pin {
  hw_gpio_t *gpio = hw_gpio_init(0, pin, hw_gpio_pwm);
  if (gpio == NULL) {
    return nil;
  }
  hw_pwm_t *pwm = hw_pwm_init(gpio, NULL, NULL, NULL);
  if (pwm == NULL) {
    hw_gpio_deinit(gpio);
    return nil;
  }
  return [self lightWithLED:hw_led_init_pwm(pwm)
                       gpios:(hw_gpio_t *[3]){gpio}
                        pwms:(hw_pwm_t *[3]){pwm}
                       count:1];
}

// Each pin starts off, and the LED holds it off as it starts. All three pins are taken
// before any PWM is, so a pin which is in use fails before a PWM slice it shares with
// another light, such as GP6 and GP7's, is touched.
+ (NXLight *)rgbWithRedPin:(uint8_t)red
                  greenPin:(uint8_t)green
                   bluePin:(uint8_t)blue
                  inverted:(BOOL)inverted {
  if (red == green || green == blue || red == blue) {
    return nil;
  }
  const uint8_t pins[3] = {red, green, blue};
  hw_gpio_t *gpio[3] = {NULL};
  hw_pwm_t *pwm[3] = {NULL};
  hw_pwm_config_t config = {
      .period_ns = NXLIGHT_RGB_PERIOD_NS, .duty_percent = inverted ? 100.0f : 0.0f, .enabled = true};
  for (int i = 0; i < 3; i++) {
    gpio[i] = hw_gpio_init(0, pins[i], hw_gpio_pwm);
    if (gpio[i] == NULL) {
      release_pins(gpio, pwm);
      return nil;
    }
  }
  for (int i = 0; i < 3; i++) {
    pwm[i] = hw_pwm_init(gpio[i], NULL, NULL, &config);
    if (pwm[i] == NULL) {
      release_pins(gpio, pwm);
      return nil;
    }
  }
  return [self lightWithLED:hw_led_init_rgb(pwm[0], pwm[1], pwm[2], inverted)
                       gpios:gpio
                        pwms:pwm
                       count:1];
}

+ (NXLight *)neopixelWithPin:(uint8_t)pin count:(uint8_t)count {
  if (count == 0) {
    return nil;
  }
  hw_gpio_t *gpio = hw_gpio_init(0, pin, hw_gpio_output);
  if (gpio == NULL) {
    return nil;
  }
  return [self lightWithLED:hw_led_init_neopixel(gpio, count)
                       gpios:(hw_gpio_t *[3]){gpio}
                        pwms:NULL
                       count:count];
}

+ (NXLight *)deviceWithName:(NXString *)name {
  if (name == nil) {
    return nil;
  }
  return [self lightWithLED:hw_led_init_device([name cStr]) gpios:NULL pwms:NULL count:1];
}

// The LED goes first, as it uses the PWMs and the pins, unless it's its owner's
- (void)dealloc {
  if (_owner != nil) {
    [_owner release];
  } else {
    hw_led_deinit(_led);
    release_pins((hw_gpio_t **)_gpio, (hw_pwm_t **)_pwm);
  }
  [super dealloc];
}

///////////////////////////////////////////////////////////////////////////////
// PROPERTIES

- (size_t)count {
  return _count;
}

///////////////////////////////////////////////////////////////////////////////
// METHODS

// Every LED at once, so a chain is sent once
- (void)setBoolValue:(BOOL)value {
  hw_led_set(_led, HW_LED_INDEX_ALL, value);
}

- (void)setBoolValue:(BOOL)value atIndex:(size_t)index {
  if (index < _count) {
    hw_led_set(_led, (uint8_t)index, value);
  }
}

- (void)setBrightness:(float)brightness {
  hw_led_set_brightness(_led, HW_LED_INDEX_ALL, percent(brightness));
}

- (void)setBrightness:(float)brightness atIndex:(size_t)index {
  if (index < _count) {
    hw_led_set_brightness(_led, (uint8_t)index, percent(brightness));
  }
}

- (void)setColor:(NXColor *)color {
  hw_led_set_color(_led, HW_LED_INDEX_ALL, color == nil ? PIX_COLOR_NONE : [color rgbaValue]);
}

- (void)setColor:(NXColor *)color atIndex:(size_t)index {
  if (index < _count) {
    hw_led_set_color(_led, (uint8_t)index, color == nil ? PIX_COLOR_NONE : [color rgbaValue]);
  }
}

- (BOOL)blinkWithInterval:(NXDuration)interval repeats:(BOOL)repeats {
  return [self blinkWithInterval:interval repeats:repeats atIndex:0];
}

- (BOOL)blinkWithInterval:(NXDuration)interval repeats:(BOOL)repeats atIndex:(size_t)index {
  uint32_t ms = milliseconds(interval);
  return ms > 0 && index < _count && hw_led_blink(_led, (uint8_t)index, ms, repeats);
}

- (void)clear {
  hw_led_clear(_led);
}

@end

@implementation NXLight (Made)

// A light for an LED which it made, which is off, or nil if there's none, when its
// PWMs and pins, either of which can be NULL, are released
+ (NXLight *)lightWithLED:(hw_led_t *)led
                    gpios:(hw_gpio_t *const[3])gpio
                     pwms:(hw_pwm_t *const[3])pwm
                    count:(uint8_t)count {
  hw_gpio_t *const none_gpio[3] = {NULL};
  hw_pwm_t *const none_pwm[3] = {NULL};
  gpio = gpio == NULL ? none_gpio : gpio;
  pwm = pwm == NULL ? none_pwm : pwm;
  NXLight *light = led == NULL ? nil : [[[self alloc] init] autorelease];
  if (light == nil) {
    hw_led_deinit(led);
    release_pins(gpio, pwm);
    return nil;
  }
  light->_led = led;
  for (int i = 0; i < 3; i++) {
    light->_gpio[i] = gpio[i];
    light->_pwm[i] = pwm[i];
  }
  light->_count = count == 0 ? 1 : count;
  hw_led_clear(led);
  return light;
}

@end

@implementation NXLight (Private)

// A light for its owner's LED, as it is
+ (NXLight *)lightWithLED:(hw_led_t *)led owner:(id)owner count:(uint8_t)count {
  if (led == NULL || owner == nil) {
    return nil;
  }
  NXLight *light = [[[self alloc] init] autorelease];
  if (light != nil) {
    light->_led = led;
    light->_owner = [owner retain];
    light->_count = count == 0 ? 1 : count;
  }
  return light;
}

@end
