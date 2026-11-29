/**
 * @file NXGeometry.h
 * @brief Defines points, sizes and rectangles, in pixels.
 */
#pragma once
#include <stdint.h>

/**
 * @brief A point, in pixels from the top left.
 * @ingroup Graphics
 */
typedef struct {
  int16_t x; ///< Pixels from the left
  int16_t y; ///< Pixels from the top
} NXPoint;

/**
 * @brief A size, in pixels.
 * @ingroup Graphics
 */
typedef struct {
  uint16_t width;  ///< Width
  uint16_t height; ///< Height
} NXSize;

/**
 * @brief A rectangle: its top left, and its size.
 * @ingroup Graphics
 */
typedef struct {
  NXPoint origin; ///< Its top left
  NXSize size;    ///< Its size
} NXRect;

/**
 * @brief Returns a point.
 * @ingroup Graphics
 */
static inline NXPoint NXMakePoint(int16_t x, int16_t y) {
  NXPoint point = {x, y};
  return point;
}

/**
 * @brief Returns a size.
 * @ingroup Graphics
 */
static inline NXSize NXMakeSize(uint16_t width, uint16_t height) {
  NXSize size = {width, height};
  return size;
}

/**
 * @brief Returns a rectangle.
 * @ingroup Graphics
 */
static inline NXRect NXMakeRect(int16_t x, int16_t y, uint16_t width, uint16_t height) {
  NXRect rect = {{x, y}, {width, height}};
  return rect;
}
