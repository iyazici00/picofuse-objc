#pragma once
#include <Graphics/Graphics.h>
#include <picofuse/pix.h>

@interface NXGraphicsContext (Private)
// The bitmap a display's drawn on, while it's drawn, with blending on, or NULL after
- (void)setBitmap:(pix_bitmap_t *)bitmap;
@end
