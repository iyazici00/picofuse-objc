# Bounces a square around a display until it's interrupted: a window on a Mac or
# Linux, or the screen on Linux without one, or a Pimoroni Pico Display Pack on a
# board. Built as examples/helloworld is.
cmake_minimum_required(VERSION 3.20)

# The installation they're in, wherever it was unpacked, which has picofuse's helper,
# or else /opt/picofuse, as from the source
get_filename_component(_picofuse_prefix "${CMAKE_CURRENT_LIST_DIR}/../.." ABSOLUTE)
if(NOT EXISTS "${_picofuse_prefix}/cmake/picofuse_executable.cmake")
    set(_picofuse_prefix "/opt/picofuse")
endif()
set(PICOFUSE_PREFIX "${_picofuse_prefix}" CACHE PATH "Prefix of the picofuse installation")
include("${PICOFUSE_PREFIX}/cmake/picofuse_objc.cmake")

project(bounce C)

picofuse_objc_executable(NAME bounce SOURCES main.m FRAMEWORKS Graphics)
