#include <Graphics/Graphics.h>
#include <picofuse/dev/drm.h>

@implementation DRMDisplay

+ (DRMDisplay *)display {
  return [self displayWithDevice:nil];
}

+ (DRMDisplay *)displayWithDevice:(NXString *)device {
  return [[[self alloc] initWithDevice:device] autorelease];
}

+ (DRMDisplay *)displayWithDevice:(NXString *)device rotation:(uint16_t)rotation {
  return [[[self alloc] initWithDevice:device rotation:rotation] autorelease];
}

- (id)initWithDevice:(NXString *)device {
  return [self initWithDevice:device rotation:0];
}

- (id)initWithDevice:(NXString *)device rotation:(uint16_t)rotation {
  return [super initWithDisplay:dev_drm_init(device == nil ? NULL : [device cStr], rotation)];
}

@end
