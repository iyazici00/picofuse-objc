#include "NXObject+Private.h"
#include <Foundation/Foundation.h>

///////////////////////////////////////////////////////////////////////////////
// PRIVATE METHODS

// A part from 0 to 1, clamped, as one of 256 levels
static uint8_t level(float value) {
  if (!(value > 0)) { // and NaN
    return 0;
  }
  if (value >= 1) {
    return 255;
  }
  return (uint8_t)(value * 255.0f + 0.5f);
}

static pix_color_t rgba(uint8_t red, uint8_t green, uint8_t blue, uint8_t opacity) {
  return ((pix_color_t)red << 24) | ((pix_color_t)green << 16) | ((pix_color_t)blue << 8) |
         (pix_color_t)opacity;
}

// The value of a hexadecimal digit, or -1
static int hex_digit(char c) {
  if (c >= '0' && c <= '9') {
    return c - '0';
  }
  if (c >= 'a' && c <= 'f') {
    return c - 'a' + 10;
  }
  if (c >= 'A' && c <= 'F') {
    return c - 'A' + 10;
  }
  return -1;
}

@interface NXColor (Private)
- (id)initWithRGBA:(pix_color_t)rgba;
@end

@implementation NXColor

///////////////////////////////////////////////////////////////////////////////
// LIFECYCLE

+ (NXColor *)colorWithRed:(float)red green:(float)green blue:(float)blue {
  return [self colorWithRed:red green:green blue:blue opacity:1];
}

+ (NXColor *)colorWithRed:(float)red green:(float)green blue:(float)blue opacity:(float)opacity {
  return [self colorWithRGBA:rgba(level(red), level(green), level(blue), level(opacity))];
}

+ (NXColor *)colorWithHex:(NXString *)hex {
  const char *cStr = [hex cStr];
  if (cStr == NULL) {
    return nil;
  }
  // The whole length, as a constant string can have a zero in it, which isn't a digit
  size_t length = [hex length];
  if (length > 0 && cStr[0] == '#') {
    cStr++;
    length--;
  }

  int digits[8];
  if (length > 8) {
    return nil;
  }
  size_t n = 0;
  for (; n < length; n++) {
    if ((digits[n] = hex_digit(cStr[n])) < 0) {
      return nil;
    }
  }

  switch (n) {
  case 3:
    return [self colorWithRGBA:rgba((uint8_t)(digits[0] * 17), (uint8_t)(digits[1] * 17),
                                    (uint8_t)(digits[2] * 17), 255)];
  case 6:
  case 8: {
    uint8_t parts[4] = {0, 0, 0, 255};
    for (size_t i = 0; i < n / 2; i++) {
      parts[i] = (uint8_t)(digits[2 * i] * 16 + digits[2 * i + 1]);
    }
    return [self colorWithRGBA:rgba(parts[0], parts[1], parts[2], parts[3])];
  }
  default:
    return nil;
  }
}

+ (NXColor *)colorWithRGBA:(pix_color_t)value {
  return [[[self alloc] initWithRGBA:value] autorelease];
}

+ (NXColor *)blackColor {
  return [self colorWithRGBA:PIX_COLOR_BLACK];
}

+ (NXColor *)whiteColor {
  return [self colorWithRGBA:PIX_COLOR_WHITE];
}

+ (NXColor *)redColor {
  return [self colorWithRGBA:PIX_COLOR_RED];
}

+ (NXColor *)greenColor {
  return [self colorWithRGBA:PIX_COLOR_GREEN];
}

+ (NXColor *)blueColor {
  return [self colorWithRGBA:PIX_COLOR_BLUE];
}

+ (NXColor *)clearColor {
  return [self colorWithRGBA:PIX_COLOR_NONE];
}

///////////////////////////////////////////////////////////////////////////////
// PROPERTIES

- (float)red {
  return (float)pix_color_r(_rgba) / 255.0f;
}

- (float)green {
  return (float)pix_color_g(_rgba) / 255.0f;
}

- (float)blue {
  return (float)pix_color_b(_rgba) / 255.0f;
}

- (float)opacity {
  return (float)pix_color_a(_rgba) / 255.0f;
}

- (pix_color_t)rgbaValue {
  return _rgba;
}

- (NXColor *)colorWithOpacity:(float)opacity {
  return [NXColor colorWithRGBA:(_rgba & 0xFFFFFF00u) | level(opacity)];
}

///////////////////////////////////////////////////////////////////////////////
// EQUALITY

- (uintptr_t)hash {
  return NXHashFold(_rgba);
}

- (BOOL)isEqual:(id)other {
  if (other == self) {
    return YES;
  }
  return other != nil && object_isKindOfClass(other, [NXColor class]) &&
         ((NXColor *)other)->_rgba == _rgba;
}

///////////////////////////////////////////////////////////////////////////////
// DESCRIPTION

- (NXString *)description {
  if (pix_color_a(_rgba) == 255) {
    return [NXString stringWithFormat:@"#%06X", (unsigned)(_rgba >> 8)];
  }
  return [NXString stringWithFormat:@"#%08X", (unsigned)_rgba];
}

@end

@implementation NXColor (Private)

- (id)initWithRGBA:(pix_color_t)value {
  self = [super init];
  if (self != nil) {
    _rgba = value;
  }
  return self;
}

@end
