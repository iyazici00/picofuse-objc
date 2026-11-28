/**
 * @file NXSerialPort.h
 * @brief Defines NXSerialPort, a stream on a UART.
 */
#pragma once
#include <Foundation/Foundation.h>

/**
 * @brief A UART, as a stream: a Pico's pins, or a host's serial device.
 * @ingroup Application
 *
 * It's read and written as any other NXStream, with eight data bits, no parity and one
 * stop bit, and no flow control. To be sent a message when there's something to read,
 * or room to write, attach it to the application with NXStreamSource.
 *
 * On a Pico, what's read is buffered by an interrupt, and so is what's written: a write
 * which doesn't all fit writes what does. On a host, a background thread reads, and a
 * write waits until it's all been taken.
 *
 * \headerfile NXSerialPort.h Application/Application.h
 */
@interface NXSerialPort : NXStream {
@private
  void *_rx; ///< The receive pin, on a Pico, or NULL
  void *_tx; ///< The transmit pin, on a Pico, or NULL
}

/**
 * @brief Returns a serial port on a Pico's pins, in bank 0.
 * @param rxPin The pin it receives on.
 * @param txPin The pin it transmits on, of the same UART.
 * @param baudRate The baud rate.
 * @return The port, or nil if the pins aren't a UART's, the UART is in use, or it's not
 * a Pico.
 */
+ (NXSerialPort *)serialPortWithRx:(uint8_t)rxPin tx:(uint8_t)txPin baudRate:(uint32_t)baudRate;

/**
 * @brief Returns a serial port on a host's device.
 * @param path The device, such as "/dev/ttyUSB0" or "/dev/cu.usbserial-1420".
 * @param baudRate The baud rate, one of the standard ones from 50 to 230400.
 * @return The port, or nil if the device can't be opened, the baud rate isn't
 * supported, or it's a Pico.
 */
+ (NXSerialPort *)serialPortWithDevice:(NXString *)path baudRate:(uint32_t)baudRate;

/**
 * @brief Waits until what's been written has been sent.
 * @param timeout How long to wait at most, or 0 to only check. A host's device isn't
 * bounded by it, but waits until it's sent.
 * @return YES if it's been sent, or NO if it hadn't when the timeout passed.
 */
- (BOOL)flushWithTimeout:(NXDuration)timeout;

@end
