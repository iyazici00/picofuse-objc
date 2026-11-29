#include <Graphics/Graphics.h>
#include <picofuse/dev/sdl.h>

@implementation SDLDisplay

+ (SDLDisplay *)displayWithTitle:(NXString *)title size:(NXSize)size {
  return [[[self alloc] initWithTitle:title size:size] autorelease];
}

- (id)initWithTitle:(NXString *)title size:(NXSize)size {
  pix_display_t *display = NULL;
  if (size.width > 0 && size.height > 0) {
    display = dev_sdl_init(title == nil ? NULL : [title cStr],
                           (pix_size_t){.w = size.width, .h = size.height}, PIX_FMT_RGB888,
                           dev_sdl_centered);
  }
  return [super initWithDisplay:display];
}

@end
