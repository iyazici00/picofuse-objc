#include "../Application/NXApplication+Private.h"
#include "../Application/NXEventSource+Private.h"
#include "NXGraphicsContext+Private.h"
#include <Graphics/Graphics.h>
#include <picofuse/pix.h>
#include <runtime/gcc/runtime.h>

// The most displays redrawn on one pass of the run loop: pix redraws one a call
#define NXDISPLAY_POLLS 8

@interface NXDisplay (Private) <NXEventSourcePrivate>
- (void)drawBitmap:(pix_bitmap_t *)bitmap;
@end

// On worker 0, after the run loop's HID: each display which has changed, is ready, and
// is attached, so has a draw callback, is drawn
static void poll_displays(void) {
  NXAutoreleasePool *pool = [[NXAutoreleasePool alloc] init];
  for (int i = 0; i < NXDISPLAY_POLLS && pix_poll(); i++) {
  }
  [pool release];
}

// pix's draw callback, while it's attached: pix_display_deinit() waits for it to
// return, so the display is there until it does
static void draw_display(pix_display_t *display, pix_bitmap_t *bitmap, void *userdata) {
  (void)display;
  [(NXDisplay *)userdata drawBitmap:bitmap];
}

@implementation NXDisplay

- (id)initWithDisplay:(pix_display_t *)display {
  self = [super init];
  if (self == nil) {
    return nil;
  }
  _display = display;
  _context = [[NXGraphicsContext alloc] init];
  if (_display == NULL || _context == nil) {
    [self release];
    return nil;
  }
  return self;
}

- (void)dealloc {
  // It isn't attached, as the application retains it then, so isn't drawn from here,
  // and freeing the pix display waits for a draw which is running
  if (_display != NULL) {
    pix_display_set_callback(_display, NULL, NULL);
    [self deinitDisplay:_display];
    _display = NULL;
  }
  [_context release];
  [super dealloc];
}

- (void)deinitDisplay:(pix_display_t *)display {
  pix_display_deinit(display);
}

- (pix_display_t *)display {
  return _display;
}

- (NXSize)size {
  pix_size_t size = pix_display_size(_display);
  return NXMakeSize(size.w, size.h);
}

- (id<NXDisplayDelegate>)delegate {
  return _delegate;
}

- (void)setDelegate:(id<NXDisplayDelegate>)delegate {
  _delegate = delegate;
  [self setNeedsDisplay];
}

- (void)setInterval:(NXDuration)interval {
  uint32_t ms = interval <= 0 ? 0 : NXDurationMilliseconds(interval);
  pix_display_set_interval(_display, interval > 0 && ms == 0 ? 1 : ms);
}

- (void)setNeedsDisplay {
  pix_display_invalidate_all(_display);
}

- (void)setNeedsDisplayInRect:(NXRect)rect {
  pix_display_invalidate(_display, (pix_point_t){.x = rect.origin.x, .y = rect.origin.y},
                         (pix_size_t){.w = rect.size.width, .h = rect.size.height});
}

- (BOOL)isAttached {
  return _attached;
}

@end

@implementation NXDisplay (Private)

// The delegate draws what has changed, if it can, with the context for this bitmap
- (void)drawBitmap:(pix_bitmap_t *)bitmap {
  pix_point_t origin = {0};
  pix_size_t size = bitmap->size;
  pix_display_dirty(_display, &origin, &size);
  NXRect rect = NXMakeRect(origin.x, origin.y, size.w, size.h);

  id<NXDisplayDelegate> delegate = _delegate;
  SEL selector = @selector(display:drawRect:inContext:);
  if (delegate != nil && class_respondsToSelector(object_getClass(delegate), selector)) {
    [_context setBitmap:bitmap];
    void (*imp)(void) = (void (*)(void))objc_msg_lookup(delegate, selector);
    ((void (*)(id, SEL, id, NXRect, id))imp)(delegate, selector, self, rect, _context);
    [_context setBitmap:NULL];
  }
}

// It's drawn while it's attached, and the application runs
- (BOOL)attachToHID:(hid_t *)hid {
  (void)hid;
  if (!NXApplicationAddPoll(poll_displays)) {
    return NO;
  }
  _attached = YES;
  pix_display_set_callback(_display, draw_display, self);
  return YES;
}

- (void)detachFromHID:(hid_t *)hid {
  (void)hid;
  pix_display_set_callback(_display, NULL, NULL);
  _attached = NO;
}

- (BOOL)ownsEvent:(hid_event_t *)event {
  (void)event;
  return NO;
}

- (void)handleEvent:(hid_event_t *)event {
  (void)event;
}

@end

@implementation NXApplication (Graphics)

- (BOOL)attachDisplay:(NXDisplay *)display {
  return [self attachEventSource:display];
}

- (void)detachDisplay:(NXDisplay *)display {
  [self detachEventSource:display];
}

@end
