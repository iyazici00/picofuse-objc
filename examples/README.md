# Examples

Small programs using the Application framework, built against an installation of picofuse and picofuse-objc. They're installed with it, in `examples`, such as `/opt/picofuse/examples`.

| Example | What it does | Mac | Linux | Pico boards |
| --- | --- | --- | --- | --- |
| [blink](blink) | Blinks the board's LED until it's interrupted | No LED | Yes, as root, with an `ACT` or `led0` LED, such as a Raspberry Pi | Yes, every 250ms, until it's turned off |
| [helloworld](helloworld) | Prints "Hello world", then quits | Yes | Yes | Yes |
| [temperature](temperature) | Prints the temperature whenever it changes | No sensor | Yes, with a thermal zone or hwmon sensor | Yes, the chip's own sensor, at a 1 second interval |
| [userbutton](userbutton) | Prints when the user button is pressed or released | No button | No button | Only boards with a button, such as the Presto and the Pimoroni LiPo |

Where there's no LED, sensor or button, the example prints that and quits with status 1. blink's `--interval`, `-i` is how long the LED is on, and off, for, such as `100ms`, which is 250ms by default.

## Building

All of them, for the Mac or Linux:

```sh
cmake -S /opt/picofuse/examples -B build-examples
cmake --build build-examples
build-examples/helloworld/helloworld
```

Or just one, with `cmake -S /opt/picofuse/examples/helloworld -B build-helloworld`.

For a Pico board, add `-D PICO_BOARD=pico_w` or another board. That makes `build-examples/helloworld/helloworld.elf`, which can be flashed in one of three ways:

- **Over USB, with picotool:** hold BOOTSEL while plugging the board in, then load the ELF and run it:

  ```sh
  picotool load -x build-examples/helloworld/helloworld.elf
  ```

- **Over USB, as a UF2 file:** make one with picotool, then copy it to the drive which the board appears as in BOOTSEL mode, such as `RPI-RP2`:

  ```sh
  picotool uf2 convert build-examples/helloworld/helloworld.elf build-examples/helloworld/helloworld.uf2
  ```

- **With a debug probe, with openocd:** the target is `target/rp2040.cfg` for an RP2040 board such as the Pico W, or `target/rp2350.cfg` for an RP2350 board such as the Pico 2:

  ```sh
  openocd -f interface/cmsis-dap.cfg -f target/rp2040.cfg -c "adapter speed 5000" \
    -c "program build-examples/helloworld/helloworld.elf verify reset exit"
  ```

The examples in an installation are built against that installation, wherever it was unpacked. Copied elsewhere, they're built against `/opt/picofuse`, unless `-D PICOFUSE_PREFIX` names another. On a Mac, GCC comes from Homebrew, or set `-D CMAKE_C_COMPILER` to use another compiler.

## Running on a board

Logging output (stdout) goes over the board's USB port, as a serial port, such as `/dev/cu.usbmodem*` on a
Mac or `/dev/ttyACM*` on Linux. A program waits up to 5 seconds for a terminal to open the port when it
starts, so open one straight after flashing, or leave open one which reconnects, such as `tio`.

This needs the board's picofuse to have been built from mutablelogic/picofuse#67 or later, which waits for the terminal and halts cleanly. Without it, output is lost before a terminal opens the port, and an example which quits faults. Building an example doesn't rebuild picofuse.
