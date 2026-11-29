// NXColor: made from parts, hexadecimal and picofuse's colors, its parts, opacity,
// equality and description
#include <Foundation/Foundation.h>
#include <test/test.h>

test_main(0) {
  NXAutoreleasePool *pool = [[NXAutoreleasePool alloc] init];

  // From parts, which are clamped, and rounded to one of 256 levels
  NXColor *orange = [NXColor colorWithRed:1 green:0.5f blue:0 opacity:1];
  test_assert(orange != nil && [orange rgbaValue] == 0xFF8000FFu);
  test_assert([[NXColor colorWithRed:2 green:-1 blue:0.25f] rgbaValue] == 0xFF0040FFu);
  test_assert([orange red] == 1 && [orange blue] == 0 && [orange opacity] == 1);
  test_assert([orange green] == 128.0f / 255.0f);

  // From hexadecimal, with or without "#", in either case
  test_assert([[NXColor colorWithHex:@"#FF8000"] isEqual:orange]);
  test_assert([[NXColor colorWithHex:@"ff8000"] isEqual:orange]);
  test_assert([[NXColor colorWithHex:@"#F80"] rgbaValue] == 0xFF8800FFu);
  test_assert([[NXColor colorWithHex:@"#11223344"] rgbaValue] == 0x11223344u);
  test_assert([NXColor colorWithHex:nil] == nil);
  test_assert([NXColor colorWithHex:@""] == nil);
  test_assert([NXColor colorWithHex:@"#"] == nil);
  test_assert([NXColor colorWithHex:@"#FF80"] == nil);
  test_assert([NXColor colorWithHex:@"#FF800"] == nil);
  test_assert([NXColor colorWithHex:@"#FF8000FF0"] == nil);
  test_assert([NXColor colorWithHex:@"#GG8000"] == nil);
  test_assert([NXColor colorWithHex:@"##FF8000"] == nil);
  test_assert([NXColor colorWithHex:@"#FF8000\0"] == nil); // a zero isn't a digit
  test_assert([NXColor colorWithHex:@"#FF8000\0junk"] == nil);
  test_assert([NXColor colorWithHex:@"#F80\0\0\0"] == nil);

  // Named colors are picofuse's
  test_assert([[NXColor redColor] rgbaValue] == PIX_COLOR_RED);
  test_assert([[NXColor greenColor] rgbaValue] == PIX_COLOR_GREEN);
  test_assert([[NXColor blueColor] rgbaValue] == PIX_COLOR_BLUE);
  test_assert([[NXColor whiteColor] rgbaValue] == PIX_COLOR_WHITE);
  test_assert([[NXColor blackColor] rgbaValue] == PIX_COLOR_BLACK);
  test_assert([[NXColor clearColor] rgbaValue] == PIX_COLOR_NONE && [[NXColor clearColor] opacity] == 0);

  // Another opacity keeps the color
  NXColor *faint = [orange colorWithOpacity:0.25f];
  test_assert([faint rgbaValue] == 0xFF800040u && [orange rgbaValue] == 0xFF8000FFu);

  // Equality and hashes
  test_assert([orange isEqual:[NXColor colorWithRGBA:0xFF8000FFu]]);
  test_assert([orange hash] == [[NXColor colorWithRGBA:0xFF8000FFu] hash]);
  test_assert(![orange isEqual:faint] && ![orange isEqual:nil] && ![orange isEqual:@"#FF8000"]);

  // Described in hexadecimal, with the opacity unless it's opaque
  test_assert_strequal([[orange description] cStr], "#FF8000");
  test_assert_strequal([[faint description] cStr], "#FF800040");
  test_assert_strequal([[[NXColor clearColor] description] cStr], "#00000000");
  test_assert([[NXColor colorWithHex:[faint description]] isEqual:faint]);

  [pool release];
}
