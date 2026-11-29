/**
 * @file NXNetworkTime.h
 * @brief Defines NXNetworkTime, the time from an NTP server.
 */
#pragma once
#include <Application/NXEventSource.h>
#include <Foundation/Foundation.h>

/**
 * @brief The time from an NTP server, by its name or address, as an event source of
 * the application, which sends a target an NXNetworkEventTime with each time it
 * gets.
 * @ingroup Network
 *
 * While it's attached, it asks the server as it's attached, and then at its
 * interval, or after 10 seconds when it gets no reply, as when there's no network
 * yet; it never waits, so the run loop doesn't. A server's name is looked up each
 * time it asks, usually from the DNS resolver's cache, so a pool's servers change.
 * The time is UTC, and it doesn't set the clock. There's one at a time.
 *
 * \code
 * NXNetworkTime *time = [NXNetworkTime timeWithHost:@"pool.ntp.org" interval:NXHour];
 * [time setTarget:self selector:@selector(time:)];
 * [[NXApplication sharedApplication] attachEventSource:time];
 *
 * - (void)time:(NXNetworkEvent *)event {
 *   NXLog(@"It's %@", [event date]);
 * }
 * \endcode
 *
 * The message is sent on any of the run loop's workers, while it's attached: once
 * -[NXApplication detachEventSource:] returns, none is being sent, unless it was
 * called from one.
 *
 * \headerfile NXNetworkTime.h Network/Network.h
 */
@interface NXNetworkTime : NXObject <NXEventSource> {
@private
  void *_ntp;           ///< picofuse's net_ntp_t
  NXString *_host;      ///< Its server's name or address, or nil for the default
  NXDuration _interval; ///< How often it asks, once it's had a reply
  id _target;           ///< Retained, or nil
  SEL _selector;        ///< Has an NXNetworkEvent as its argument
  void *_device;        ///< picofuse's HID device while it's attached, or NULL
  id _dispatch;         ///< The messages it's sending
}

/**
 * @brief Returns the time from time.cloudflare.com's address, asked each hour.
 * @return It, or nil if there's one already.
 */
+ (NXNetworkTime *)defaultTime;

/**
 * @brief Returns the time from a server, by its name, such as @"pool.ntp.org", or
 * its address, asked at an interval.
 * @param host Its name or address, or nil for time.cloudflare.com's address.
 * @param interval How often it asks, once it's had a reply, rounded up to a
 * millisecond, or 0 for an hour.
 * @return It, or nil if there's one already, the interval's negative, or the name
 * won't do.
 */
+ (NXNetworkTime *)timeWithHost:(NXString *)host interval:(NXDuration)interval;

/**
 * @brief Returns its server's name or address, or nil for the default.
 */
- (NXString *)host;

/**
 * @brief Returns how often it asks, once it's had a reply.
 */
- (NXDuration)interval;

/**
 * @brief Sets what's sent each time it gets, or nil for none, and returns NO,
 * changing nothing, if the selector isn't a method of the target which takes one
 * object.
 */
- (BOOL)setTarget:(id)target selector:(SEL)selector;

/**
 * @brief Returns YES if it's attached, and so asks its server.
 */
- (BOOL)isAttached;

@end
