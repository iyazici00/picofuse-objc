#include "../Application/NXLight+Private.h"
#include <Graphics/Graphics.h>
#include <picofuse/dev/pimoroni/picodisplay.h>

@implementation PimoroniDisplayPack

+ (PimoroniDisplayPack *)displayPack {
  return [self displayPackWithRotation:90];
}

+ (PimoroniDisplayPack *)displayPackWithRotation:(uint16_t)rotation {
  return [[[self alloc] initWithRotation:rotation] autorelease];
}

// The pack owns its display, so it's freed with the pack
- (id)initWithRotation:(uint16_t)rotation {
  dev_picodisplay_t *pack = dev_picodisplay_init(rotation);
  _pack = pack;
  return [super initWithDisplay:dev_picodisplay_display(pack)];
}

- (NXLight *)light {
  return [NXLight lightWithLED:dev_picodisplay_led(_pack) owner:self count:1];
}

- (NXLight *)backlight {
  return [NXLight lightWithLED:dev_picodisplay_backlight(_pack) owner:self count:1];
}

- (void)deinitDisplay:(pix_display_t *)display {
  (void)display;
  dev_picodisplay_deinit(_pack);
  _pack = NULL;
}

@end
