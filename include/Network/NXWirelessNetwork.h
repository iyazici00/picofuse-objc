/**
 * @file NXWirelessNetwork.h
 * @brief Defines NXWirelessNetwork, a Wi-Fi network, found by a scan or named.
 */
#pragma once
#include <Foundation/Foundation.h>

/**
 * @brief How a Wi-Fi network is secured, which can be combined, as a network can
 * offer more than one.
 * @ingroup Network
 */
typedef enum {
  NXWirelessSecurityOpen = (1 << 0),       ///< Open, with no password
  NXWirelessSecurityWEP = (1 << 1),        ///< WEP, which is broken
  NXWirelessSecurityWPA = (1 << 2),        ///< WPA, TKIP
  NXWirelessSecurityWPAAES = (1 << 3),     ///< WPA, AES
  NXWirelessSecurityWPA2 = (1 << 4),       ///< WPA2, TKIP
  NXWirelessSecurityWPA2AES = (1 << 5),    ///< WPA2, AES
  NXWirelessSecurityWPA3 = (1 << 6),       ///< WPA3, SAE
  NXWirelessSecurityEnterprise = (1 << 7), ///< 802.1X, with an account
} NXWirelessSecurity;

/**
 * @brief A Wi-Fi network: one a scan found, or one named to join.
 * @ingroup Network
 *
 * It can't change, so any number of threads can use it at once.
 *
 * \headerfile NXWirelessNetwork.h Network/Network.h
 */
@interface NXWirelessNetwork : NXObject {
@private
  NXString *_ssid;              ///< Its name
  uint8_t _bssid[6];            ///< Its access point's address, or zeros
  NXWirelessSecurity _security; ///< How it's secured, or 0 if it's not known
  uint8_t _channel;             ///< Its channel, or 0 if it's not known
  int16_t _rssi;                ///< Its signal, in dBm, or 0 if it's not known
}

/**
 * @brief Returns a network named to join, or nil if the name's empty, or longer than
 * Wi-Fi allows, 32 bytes.
 */
+ (NXWirelessNetwork *)networkWithName:(NXString *)name;

/**
 * @brief Returns its name, its SSID.
 */
- (NXString *)name;

/**
 * @brief Returns its access point's address, as "aa:bb:cc:dd:ee:ff", or nil for a
 * network which was only named.
 */
- (NXString *)bssid;

/**
 * @brief Returns how it's secured, or 0 for a network which was only named.
 */
- (NXWirelessSecurity)security;

/**
 * @brief Returns its channel, or 0 for a network which was only named.
 */
- (uint8_t)channel;

/**
 * @brief Returns its signal strength, in dBm, which is higher the stronger, or 0 for a
 * network which was only named.
 */
- (int16_t)rssi;

@end
