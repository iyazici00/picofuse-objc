# bounce's display, which is all that's linked: sdl, a window on a Mac or Linux; drm,
# the whole screen on Linux without a window system; presto, a Pimoroni Presto at
# 480x480 and 200 MHz; or displaypack, a Pimoroni Pico Display Pack. By default, a
# window on a host, a Presto on its own board, and a Display Pack on any other. Read
# by CMakeLists.txt here, and by the build's tests, which build every example, and
# which compile it with EXAMPLE_DEFINITIONS.
set(_bounce_displays sdl drm presto displaypack)
if(PICO_BOARD STREQUAL "pimoroni_presto")
    set(_bounce_display presto)
elseif(PICO_BOARD)
    set(_bounce_display displaypack)
else()
    set(_bounce_display sdl)
endif()
set(BOUNCE_DISPLAY "${_bounce_display}" CACHE STRING "bounce's display: ${_bounce_displays}")
set_property(CACHE BOUNCE_DISPLAY PROPERTY STRINGS ${_bounce_displays})
if(NOT BOUNCE_DISPLAY IN_LIST _bounce_displays)
    message(FATAL_ERROR "BOUNCE_DISPLAY is ${BOUNCE_DISPLAY}, not one of: ${_bounce_displays}")
endif()
string(TOUPPER "${BOUNCE_DISPLAY}" _bounce_display)
set(EXAMPLE_DEFINITIONS BOUNCE_DISPLAY_${_bounce_display}=1)
