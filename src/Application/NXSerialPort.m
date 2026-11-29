#include "NXStream+Private.h"
#include <Application/Application.h>
#include <picofuse/hw.h>

@implementation NXSerialPort

+ (NXSerialPort *)serialPortWithRx:(uint8_t)rxPin tx:(uint8_t)txPin baudRate:(uint32_t)baudRate {
  if (baudRate == 0) {
    return nil;
  }
  hw_gpio_t *rx = hw_gpio_init(0, rxPin, hw_gpio_none);
  hw_gpio_t *tx = rx == NULL ? NULL : hw_gpio_init(0, txPin, hw_gpio_none);
  sys_iostream_t *stream = tx == NULL ? NULL : hw_uart_init(rx, tx, baudRate, NULL);
  if (stream == NULL) {
    if (tx != NULL) {
      hw_gpio_deinit(tx);
    }
    if (rx != NULL) {
      hw_gpio_deinit(rx);
    }
    return nil;
  }

  NXSerialPort *port = [self alloc];
  if (port == nil) {
    sys_iostream_close(stream);
    hw_gpio_deinit(tx);
    hw_gpio_deinit(rx);
    return nil;
  }

  // The stream is closed if this fails
  port = [[port initWithStream:stream] autorelease];
  if (port == nil) {
    hw_gpio_deinit(tx);
    hw_gpio_deinit(rx);
    return nil;
  }
  port->_rx = rx;
  port->_tx = tx;
  return port;
}

+ (NXSerialPort *)serialPortWithDevice:(NXString *)path baudRate:(uint32_t)baudRate {
  if (path == nil || baudRate == 0) {
    return nil;
  }
  sys_iostream_t *stream = hw_uart_init_device([path cStr], baudRate, NULL);
  if (stream == NULL) {
    return nil;
  }
  NXSerialPort *port = [self alloc];
  if (port == nil) {
    sys_iostream_close(stream);
    return nil;
  }

  // The stream is closed if this fails
  return [[port initWithStream:stream] autorelease];
}

- (BOOL)flushWithTimeout:(NXDuration)timeout {
  sys_iostream_t *stream = [self stream];
  if (stream == NULL) {
    return NO;
  }
  NXDuration ms = timeout <= 0 ? 0 : (timeout - 1) / NXMillisecond + 1;
  return hw_uart_flush(stream, ms > UINT32_MAX ? UINT32_MAX : (uint32_t)ms);
}

// The pins are released once the UART has been
- (void)close {
  [super close];
  if (_tx != NULL) {
    hw_gpio_deinit(_tx);
    _tx = NULL;
  }
  if (_rx != NULL) {
    hw_gpio_deinit(_rx);
    _rx = NULL;
  }
}

@end
