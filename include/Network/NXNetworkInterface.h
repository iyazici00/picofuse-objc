/**
 * @file NXNetworkInterface.h
 * @brief Defines NXNetworkInterface, the Wi-Fi radio.
 */
#pragma once
#include <Application/NXEventSource.h>
#include <Foundation/Foundation.h>

/**
 * @brief The Wi-Fi radio, as an event source of the application, which sends a
 * target an NXNetworkEvent for each scan result, and as it joins, connects to, or
 * leaves a network.
 * @ingroup Network
 *
 * There's one, made by the first +defaultInterface or +defaultWithCountryCode:, which
 * sets its country for as long as the program runs. There's none on a Mac, where the
 * system manages Wi-Fi and these return nil, and an application uses the system's
 * network as it is. On Linux, it's NetworkManager's Wi-Fi device, if there is one,
 * whose country is the system's. Joining, and a fresh scan, need polkit's
 * permission (see picofuse's README); without it, a scan reports the networks
 * NetworkManager found last, so a scan which succeeds may not be a fresh one.
 *
 * \code
 * NXNetworkInterface *wifi = [NXNetworkInterface defaultWithCountryCode:@"GB"];
 * if (wifi == nil) {
 *   [self start]; // the system's network
 * } else {
 *   [wifi setTarget:self selector:@selector(network:)];
 *   [[NXApplication sharedApplication] attachEventSource:wifi];
 *   [wifi joinNetwork:[NXWirelessNetwork networkWithName:@"home"] password:@"secret"];
 * }
 *
 * - (void)network:(NXNetworkEvent *)event {
 *   if ([event type] == NXNetworkEventConnected) {
 *     [self start];
 *   }
 * }
 * \endcode
 *
 * The message is sent on any of the run loop's workers, while it's attached: once
 * -[NXApplication detachEventSource:] returns, none is being sent, unless it was
 * called from one.
 *
 * \headerfile NXNetworkInterface.h Network/Network.h
 */
@interface NXNetworkInterface : NXObject <NXEventSource> {
@private
  void *_wifi;          ///< picofuse's hw_wifi_t
  NXString *_country;   ///< Its two-letter country code
  id _target;           ///< Retained, or nil
  SEL _selector;        ///< Has an NXNetworkEvent as its argument
  void *_hid;           ///< The application's HID while it's attached, or NULL
  void *_device;        ///< picofuse's HID device while it's attached, or NULL
  BOOL _accessPoint;    ///< YES while it's an access point
  id _dispatch;         ///< The messages it's sending
}

/**
 * @brief Returns the radio, for anywhere ("XX", worldwide), or nil if there isn't
 * one, or it's already been made for another country.
 */
+ (NXNetworkInterface *)defaultInterface;

/**
 * @brief Returns the radio, for a country, by its two-letter code, such as @"GB" or
 * @"US", or nil for worldwide; or nil if the code isn't two letters, there isn't a
 * radio, or it's already been made for another country.
 */
+ (NXNetworkInterface *)defaultWithCountryCode:(NXString *)code;

/**
 * @brief Returns its two-letter country code, such as @"GB", or @"XX" for worldwide.
 */
- (NXString *)countryCode;

/**
 * @brief Sets what's sent each event, or nil for none, and returns NO, changing
 * nothing, if the selector isn't a method of the target which takes one object.
 */
- (BOOL)setTarget:(id)target selector:(SEL)selector;

/**
 * @brief Starts a scan, which sends an NXNetworkEventScanned for each network it
 * finds, and then an NXNetworkEventScanDone, or returns NO if it's busy, joining or
 * scanning already.
 */
- (BOOL)scan;

/**
 * @brief Starts joining a network, with a password, or nil for an open one, which
 * sends NXNetworkEventJoining, and then NXNetworkEventConnected, or one which says
 * why it couldn't, or returns NO if it's busy.
 */
- (BOOL)joinNetwork:(NXWirelessNetwork *)network password:(NXString *)password;

/**
 * @brief Leaves the network it's joined, which sends NXNetworkEventDisconnected, or
 * returns NO if it isn't joined to one.
 */
- (BOOL)leave;

/**
 * @brief Returns its addresses, as strings, IPv4 first, which are empty until it's
 * joined a network, or its own as an access point.
 */
- (NXArray *)addresses;

/**
 * @brief Makes it an access point, which other devices join, with a name, and a
 * password, which is WPA2, or nil for an open one, leaving any network it's joined;
 * or returns NO, leaving it as it was, if it's already one, it can't be one, as
 * on Linux, or the name or password won't do: a password is 8 to 63 characters.
 *
 * It sends no events while it's one, as the radio doesn't report who joins, and it
 * can't scan or join a network until -stopAccessPoint.
 */
- (BOOL)startAccessPointWithName:(NXString *)name password:(NXString *)password;

/**
 * @brief Stops it being an access point, so it can scan and join networks again, or
 * returns NO if it isn't one.
 */
- (BOOL)stopAccessPoint;

/**
 * @brief Returns YES while it's an access point.
 */
- (BOOL)isAccessPoint;

/**
 * @brief Returns YES while it's attached to the application.
 */
- (BOOL)isAttached;

@end
