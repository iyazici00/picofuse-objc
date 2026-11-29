#include "NXEventDispatch+Private.h"

// The dispatch whose message this thread is sending, if it is
static __thread NXEventDispatch *sending = nil;

@implementation NXEventDispatch

- (id)init {
  self = [super init];
  if (self != nil) {
    _condition = [[NXCondition alloc] init];
    if (_condition == nil) {
      [self release];
      return nil;
    }
  }
  return self;
}

- (void)dealloc {
  [_condition release];
  [super dealloc];
}

- (id)enter {
  [_condition lock];
  _sending++;
  [_condition unlock];
  id previous = sending;
  sending = self;
  return previous;
}

- (void)leave:(id)previous {
  sending = previous;
  [_condition lock];
  _sending--;
  [_condition broadcast];
  [_condition unlock];
}

- (void)wait {
  if (sending == self) {
    return;
  }
  [_condition lock];
  while (_sending > 0) {
    [_condition wait];
  }
  [_condition unlock];
}

@end
