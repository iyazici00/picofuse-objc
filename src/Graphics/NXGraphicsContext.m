#include "NXGraphicsContext+Private.h"
#include <Graphics/Graphics.h>
#include <picofuse/pix.h>

// pix's point and size for ours
static inline pix_point_t pix_point(NXPoint point) {
  return (pix_point_t){.x = point.x, .y = point.y};
}

static inline pix_size_t pix_size(NXSize size) {
  return (pix_size_t){.w = size.width, .h = size.height};
}

@implementation NXGraphicsContext

- (NXSize)size {
  pix_bitmap_t *bitmap = _bitmap;
  if (bitmap == NULL) {
    return NXMakeSize(0, 0);
  }
  return NXMakeSize(bitmap->size.w, bitmap->size.h);
}

- (BOOL)blending {
  pix_bitmap_t *bitmap = _bitmap;
  return bitmap == NULL || bitmap->op == PIX_BLEND;
}

- (void)setBlending:(BOOL)blending {
  pix_bitmap_set_op(_bitmap, blending ? PIX_BLEND : PIX_SET);
}

- (void)fillWithColor:(NXColor *)color {
  pix_bitmap_t *bitmap = _bitmap;
  if (bitmap != NULL && color != nil) {
    pix_bitmap_fill_rect(bitmap, (pix_point_t){0}, bitmap->size, [color rgbaValue]);
  }
}

- (void)fillRect:(NXRect)rect withColor:(NXColor *)color {
  if (_bitmap != NULL && color != nil) {
    pix_bitmap_fill_rect(_bitmap, pix_point(rect.origin), pix_size(rect.size),
                         [color rgbaValue]);
  }
}

- (void)drawLineFrom:(NXPoint)from to:(NXPoint)to withColor:(NXColor *)color {
  if (_bitmap != NULL && color != nil) {
    pix_bitmap_draw_line(_bitmap, pix_point(from), pix_point(to), [color rgbaValue]);
  }
}

- (void)setColor:(NXColor *)color atPoint:(NXPoint)point {
  if (_bitmap != NULL && color != nil) {
    pix_bitmap_set_pixel(_bitmap, pix_point(point), [color rgbaValue]);
  }
}

- (NXColor *)colorAtPoint:(NXPoint)point {
  pix_bitmap_t *bitmap = _bitmap;
  if (bitmap == NULL || point.x < 0 || point.y < 0 || point.x >= bitmap->size.w ||
      point.y >= bitmap->size.h) {
    return nil;
  }
  return [NXColor colorWithRGBA:pix_bitmap_get_pixel(bitmap, pix_point(point))];
}

@end

@implementation NXGraphicsContext (Private)

- (void)setBitmap:(pix_bitmap_t *)bitmap {
  _bitmap = bitmap;
  pix_bitmap_set_op(bitmap, PIX_BLEND);
}

@end
