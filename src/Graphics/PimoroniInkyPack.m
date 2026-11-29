#include <Graphics/Graphics.h>
#include <picofuse/dev/pimoroni/inkypack.h>

@implementation PimoroniInkyPack

+ (PimoroniInkyPack *)inkyPack {
  return [self inkyPackWithRotation:0];
}

+ (PimoroniInkyPack *)inkyPackWithRotation:(uint16_t)rotation {
  return [[[self alloc] initWithRotation:rotation] autorelease];
}

// The pack owns its display, so it's freed with the pack
- (id)initWithRotation:(uint16_t)rotation {
  dev_uc8151_config_t config = {.rotation = rotation};
  dev_inkypack_t *pack = dev_inkypack_init(&config);
  _pack = pack;
  return [super initWithDisplay:dev_inkypack_display(pack)];
}

- (void)deinitDisplay:(pix_display_t *)display {
  (void)display;
  dev_inkypack_deinit(_pack);
  _pack = NULL;
}

@end
