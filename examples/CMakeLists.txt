# Builds all the examples, against an installation of picofuse and picofuse-objc, for the
# host:
#
#   cmake -S examples -B build-examples && cmake --build build-examples
#
# or for a board, with -D PICO_BOARD=pico_w. Each example can be built on its own too.
# Set -D PICOFUSE_PREFIX if they're installed somewhere other than /opt/picofuse.
cmake_minimum_required(VERSION 3.20)

set(PICOFUSE_PREFIX "/opt/picofuse" CACHE PATH "Prefix of the picofuse installation")
include("${PICOFUSE_PREFIX}/cmake/picofuse_objc.cmake")

project(examples C)

add_subdirectory(helloworld)
add_subdirectory(temperature)
add_subdirectory(userbutton)
