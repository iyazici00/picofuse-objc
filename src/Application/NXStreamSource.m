#include "NXEventSource+Private.h"
#include "NXMethod+Private.h"
#include "NXStream+Private.h"
#include <Application/Application.h>
#include <picofuse/hid.h>
#include <runtime/gcc/runtime.h>

// Numbers each attachment, which its events carry as the device's userdata, so those
// from one before, or from another source which had the same HID device, are ignored
static uintptr_t attachments = 0;

// YES if a selector is NULL, or a method of the target which takes one object
static BOOL takes_object(id target, SEL selector) {
  if (selector == NULL) {
    return YES;
  }
  if (NXMethodArguments(selector) != 1) {
    return NO;
  }
  const char *types = object_getMethodTypes(target, selector);
  return types != NULL && NXMethodReturnsScalar(types) && NXMethodTakesObject(types);
}

// Sends a message to the target with the stream
static void send(id target, SEL selector, NXStream *stream) {
  void (*imp)(void) = (void (*)(void))objc_msg_lookup(target, selector);
  ((void (*)(id, SEL, id))imp)(target, selector, stream);
}

@interface NXStreamSource (Private) <NXEventSourcePrivate>
@end

@implementation NXStreamSource

+ (NXStreamSource *)sourceWithStream:(NXStream *)stream
                              target:(id)target
                            readable:(SEL)readable
                            writable:(SEL)writable {
  if (stream == nil || target == nil || (readable == NULL && writable == NULL) ||
      !takes_object(target, readable) || !takes_object(target, writable)) {
    return nil;
  }
  NXStreamSource *source = [[[self alloc] init] autorelease];
  if (source != nil) {
    source->_stream = [stream retain];
    source->_target = [target retain];
    source->_readable = readable;
    source->_writable = writable;
  }
  return source;
}

- (void)dealloc {
  [_stream release];
  [_target release];
  [super dealloc];
}

- (NXStream *)stream {
  return _stream;
}

- (BOOL)isAttached {
  BOOL attached;
  @synchronized(self) {
    attached = _device != NULL;
  }
  return attached;
}

@end

@implementation NXStreamSource (Private)

// A HID stream device, whose events carry the number of this attachment. It fails if
// the stream is closed, or doesn't say when it can be read or written.
- (BOOL)attachToHID:(hid_t *)hid {
  BOOL attached = NO;
  @synchronized(self) {
    sys_iostream_t *stream = [_stream stream];
    if (_device == NULL && stream != NULL) {
      @synchronized([NXStreamSource class]) {
        _attachment = ++attachments;
      }
      _device = hid_register_iostream(hid, stream, (void *)_attachment);
    }
    attached = _device != NULL;
  }
  return attached;
}

- (void)detachFromHID:(hid_t *)hid {
  @synchronized(self) {
    if (_device != NULL) {
      hid_deregister(hid, _device);
      _device = NULL;
    }
  }
}

- (BOOL)ownsEvent:(hid_event_t *)event {
  BOOL owns;
  @synchronized(self) {
    owns = _device != NULL && event->type == hid_event_type_iostream &&
           event->device == _device && event->data.iostream.userdata == (void *)_attachment;
  }
  return owns;
}

// Sends the messages, if the event is still this attachment's
- (void)handleEvent:(hid_event_t *)event {
  if (![self ownsEvent:event]) {
    return;
  }
  sys_iostream_event_t events = event->data.iostream.events;
  [self retain];
  if ((events & sys_iostream_event_read) && _readable != NULL) {
    send(_target, _readable, _stream);
  }
  if ((events & sys_iostream_event_write) && _writable != NULL) {
    send(_target, _writable, _stream);
  }
  [self release];
}

@end
