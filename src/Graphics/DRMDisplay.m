#include <Graphics/Graphics.h>
#include <picofuse/dev/drm.h>

@implementation DRMDisplay

+ (DRMDisplay *)display {
  return [self displayWithDevice:nil];
}

+ (DRMDisplay *)displayWithDevice:(NXString *)device {
  return [[[self alloc] initWithDevice:device] autorelease];
}

- (id)initWithDevice:(NXString *)device {
  return [super initWithDisplay:dev_drm_init(device == nil ? NULL : [device cStr])];
}

@end
