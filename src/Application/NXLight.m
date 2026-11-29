#include <Application/Application.h>
#include <picofuse/hw.h>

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

@interface NXLight (Private)
+ (NXLight *)lightWithLED:(hw_led_t *)led gpio:(hw_gpio_t *)gpio pwm:(hw_pwm_t *)pwm count:(uint8_t)count;
@end

@implementation NXLight

///////////////////////////////////////////////////////////////////////////////
// LIFECYCLE

+ (NXLight *)default {
  uint8_t count = 0;
  hw_led_gpio_default(NULL, &count);
  return [self lightWithLED:hw_led_init_default() gpio:NULL pwm:NULL count:count];
}

+ (NXLight *)binaryWithPin:(uint8_t)pin {
  hw_gpio_t *gpio = hw_gpio_init(0, pin, hw_gpio_output);
  if (gpio == NULL) {
    return nil;
  }
  return [self lightWithLED:hw_led_init_gpio(gpio) gpio:gpio pwm:NULL count:1];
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
  return [self lightWithLED:hw_led_init_pwm(pwm) gpio:gpio pwm:pwm count:1];
}

+ (NXLight *)neopixelWithPin:(uint8_t)pin count:(uint8_t)count {
  if (count == 0) {
    return nil;
  }
  hw_gpio_t *gpio = hw_gpio_init(0, pin, hw_gpio_output);
  if (gpio == NULL) {
    return nil;
  }
  return [self lightWithLED:hw_led_init_neopixel(gpio, count) gpio:gpio pwm:NULL count:count];
}

+ (NXLight *)deviceWithName:(NXString *)name {
  if (name == nil) {
    return nil;
  }
  return [self lightWithLED:hw_led_init_device([name cStr]) gpio:NULL pwm:NULL count:1];
}

// The LED goes first, as it uses the PWM and the pin
- (void)dealloc {
  if (_led != NULL) {
    hw_led_deinit(_led);
  }
  if (_pwm != NULL) {
    hw_pwm_deinit(_pwm);
  }
  if (_gpio != NULL) {
    hw_gpio_deinit(_gpio);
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

- (void)setBoolValue:(BOOL)value {
  for (uint8_t i = 0; i < _count; i++) {
    hw_led_set(_led, i, value);
  }
}

- (void)setBoolValue:(BOOL)value atIndex:(size_t)index {
  if (index < _count) {
    hw_led_set(_led, (uint8_t)index, value);
  }
}

- (void)setBrightness:(float)brightness {
  for (uint8_t i = 0; i < _count; i++) {
    hw_led_set_brightness(_led, i, percent(brightness));
  }
}

- (void)setBrightness:(float)brightness atIndex:(size_t)index {
  if (index < _count) {
    hw_led_set_brightness(_led, (uint8_t)index, percent(brightness));
  }
}

- (void)setColor:(NXColor *)color {
  pix_color_t rgba = color == nil ? PIX_COLOR_NONE : [color rgbaValue];
  for (uint8_t i = 0; i < _count; i++) {
    hw_led_set_color(_led, i, rgba);
  }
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

@implementation NXLight (Private)

// A light for an LED, or nil if there's none, when the PWM and pin are released
+ (NXLight *)lightWithLED:(hw_led_t *)led gpio:(hw_gpio_t *)gpio pwm:(hw_pwm_t *)pwm count:(uint8_t)count {
  NXLight *light = led == NULL ? nil : [[[self alloc] init] autorelease];
  if (light == nil) {
    if (led != NULL) {
      hw_led_deinit(led);
    }
    if (pwm != NULL) {
      hw_pwm_deinit(pwm);
    }
    if (gpio != NULL) {
      hw_gpio_deinit(gpio);
    }
    return nil;
  }
  light->_led = led;
  light->_gpio = gpio;
  light->_pwm = pwm;
  light->_count = count == 0 ? 1 : count;
  hw_led_clear(led);
  return light;
}

@end
