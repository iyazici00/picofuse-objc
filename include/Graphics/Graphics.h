/**
 * @file Graphics.h
 * @brief Graphics framework header
 * @defgroup Graphics Graphics Framework
 * @ingroup objc
 *
 * Displays, which the application redraws when they've changed, and drawing on them.
 * NXDisplay is what every display shares. Each display is a class of its own, named
 * after it, in the Devices framework, such as SDLDisplay or PimoroniInkyPack.
 */
#pragma once
#include <Application/Application.h>

#if __OBJC__

@class NXDisplay;
@class NXGraphicsContext;

#include "NXGraphicsContext.h"
#include "NXDisplay.h"

#endif
