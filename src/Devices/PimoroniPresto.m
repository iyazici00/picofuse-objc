#include "../Application/NXLight+Private.h"
#include <Devices/Devices.h>
#include <picofuse/dev/pimoroni/presto.h>

@implementation PimoroniPresto

+ (PimoroniPresto *)presto {
  return [self prestoWithSize:240 rotation:0 clock:PimoroniPrestoClockKeep];
}

+ (PimoroniPresto *)prestoWithSize:(uint16_t)size
                          rotation:(uint16_t)rotation
                             clock:(PimoroniPrestoClock)clock {
  return [[[self alloc] initWithSize:size rotation:rotation clock:clock] autorelease];
}

// The Presto owns its display, so it's freed with the Presto
- (id)initWithSize:(uint16_t)size rotation:(uint16_t)rotation clock:(PimoroniPrestoClock)clock {
  dev_presto_t *presto = NULL;
  if ((size == 240 || size == 480) &&
      (clock == PimoroniPrestoClockKeep || clock == PimoroniPrestoClock150MHz ||
       clock == PimoroniPrestoClock200MHz)) {
    dev_presto_config_t config = {
        .size = size == 480 ? dev_presto_size_480 : dev_presto_size_240,
        .rotation = rotation,
        .clock = clock == PimoroniPrestoClock200MHz   ? dev_presto_clock_200mhz
                 : clock == PimoroniPrestoClock150MHz ? dev_presto_clock_150mhz
                                                      : dev_presto_clock_keep,
    };
    presto = dev_presto_init(&config);
  }
  _presto = presto;
  return [super initWithDisplay:dev_presto_display(presto)];
}

- (NXLight *)backlight {
  return [NXLight lightWithLED:dev_presto_backlight(_presto) owner:self count:1];
}

- (void)deinitDisplay:(pix_display_t *)display {
  (void)display;
  dev_presto_deinit(_presto);
  _presto = NULL;
}

@end
