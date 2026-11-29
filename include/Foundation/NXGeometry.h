/**
 * @file NXGeometry.h
 * @brief Defines points, sizes and rectangles, in pixels.
 */
#pragma once
#include <stdint.h>

/**
 * @brief A point, in pixels from the top left.
 * @ingroup Foundation
 */
typedef struct {
  int16_t x; ///< Pixels from the left
  int16_t y; ///< Pixels from the top
} NXPoint;

/**
 * @brief A size, in pixels.
 * @ingroup Foundation
 */
typedef struct {
  uint16_t width;  ///< Width
  uint16_t height; ///< Height
} NXSize;

/**
 * @brief A rectangle: its top left, and its size.
 * @ingroup Foundation
 */
typedef struct {
  NXPoint origin; ///< Its top left
  NXSize size;    ///< Its size
} NXRect;

/**
 * @brief Returns a point.
 * @ingroup Foundation
 */
static inline NXPoint NXMakePoint(int16_t x, int16_t y) {
  NXPoint point = {x, y};
  return point;
}

/**
 * @brief Returns a size.
 * @ingroup Foundation
 */
static inline NXSize NXMakeSize(uint16_t width, uint16_t height) {
  NXSize size = {width, height};
  return size;
}

/**
 * @brief Returns a rectangle.
 * @ingroup Foundation
 */
static inline NXRect NXMakeRect(int16_t x, int16_t y, uint16_t width, uint16_t height) {
  NXRect rect = {{x, y}, {width, height}};
  return rect;
}
