#pragma once
#include <Application/Application.h>
#include <picofuse/hw.h>

@interface NXLight (Private)
// For other frameworks: a light for an LED which something else owns, such as a
// device, which it retains, so the LED is there while the light is. It isn't freed, or
// turned off, with the light.
+ (NXLight *)lightWithLED:(hw_led_t *)led owner:(id)owner count:(uint8_t)count;
@end
