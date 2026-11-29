/**
 * @file Graphics.h
 * @brief Graphics framework header
 * @defgroup Graphics Graphics Framework
 * @ingroup objc
 *
 * Displays, which the application redraws when they've changed, and drawing on them.
 * NXDisplay is what every display shares, and each device is a class of its own, such
 * as SDLDisplay or PimoroniInkyPack, so a program only links the devices it uses.
 */
#pragma once
#include <Application/Application.h>

#if __OBJC__

@class NXDisplay;
@class NXGraphicsContext;

#include "NXGraphicsContext.h"
#include "NXDisplay.h"
#include "SDLDisplay.h"
#include "SDLInput.h"
#include "DRMDisplay.h"
#include "PimoroniDisplayPack.h"
#include "PimoroniInkyPack.h"

#endif
