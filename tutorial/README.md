# PicoFuse: Objective-C Framework for Event-Driven Embedded System Development

PicoFuse is a framework for event-driven embedded system development, providing abstractions for displays, input handling, and UI components in a lightweight and efficient manner, targetting Raspberry Pi systems, such as the RP2040, RP2350, and other boards from the Raspberry Pi family running Raspberry Pi OS.

See the [installation instructions](INSTALLATION.md) for setting up PicoFuse on your system.

## Requirements

You'll require a host system running Linux or macOS with the necessary development tools and libraries installed. For debugging, it's useful to have a Debug Probe compatible with the Raspberry Pi boards you are using.

### Supported Macintosh and Linux Hosts

Any Macintosh system running macOS should work, but it will require
[Homebrew](https://brew.sh) installed for managing dependencies.
For displays, SDL3 is used for window management and input handling.

Any Debian- or Fedora-based Linux system on AMD64 or ARM64 should work, including Raspberry Pi OS. For displays, SDL3 is used, or a framebuffer-based device can be utilized for direct rendering.

### Supported Pico Boards

All the boards that the [Pico SDK supports](https://github.com/raspberrypi/pico-sdk/tree/master/src/boards/include/boards) should theoretically be compatible with PicoFuse, but not all are presently compiled as targets.

Similarly, not all input and display devices are supported out of the box.
If your board or device is not supported, raise an issue in the [PicoFuse repository](https://github.com/mutablelogic/picofuse/issues), or a pull request with the necessary support.

### Toolchains

* CMake
* GCC or Clang compiler for the host
* ARM GCC toolchain for the Pico boards
* OpenOCD for debugging with a Debug Probe
* Python for running Pico SDK scripts
