/**
 * @file Devices.h
 * @brief Devices framework header
 * @defgroup Devices Devices Framework
 * @ingroup objc
 *
 * A class for each device, named after it: displays, such as SDLDisplay, DRMDisplay and
 * Pimoroni's packs, which are NXDisplays, and inputs, such as SDLInput and LinuxInput,
 * which send NXKeyEvents and NXMoveEvents. Each is a file of its own, so a program only
 * links the devices it uses, and their drivers. It includes the Graphics and Application
 * frameworks.
 */
#pragma once
#include <Application/Application.h>
#include <Graphics/Graphics.h>

#if __OBJC__

#include "SDLDisplay.h"
#include "SDLInput.h"
#include "DRMDisplay.h"
#include "PimoroniDisplayPack.h"
#include "PimoroniInkyPack.h"
#include "PimoroniPresto.h"
#include "LinuxInput.h"

#endif
