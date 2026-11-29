/**
 * @file NXNetworkEvent.h
 * @brief Defines NXNetworkEvent, what a network interface sends its target.
 */
#pragma once
#include <Network/NXWirelessNetwork.h>

/**
 * @brief What happened to a network interface.
 * @ingroup Network
 */
typedef enum {
  NXNetworkEventScanned = 0,      ///< A scan found a network, which is -network
  NXNetworkEventScanDone,         ///< A scan's finished
  NXNetworkEventJoining,          ///< It's joining a network
  NXNetworkEventConnected,        ///< It's joined a network, which is -network
  NXNetworkEventStatus,           ///< It's still joined, with -network's signal now
  NXNetworkEventDisconnected,     ///< It's left a network, or lost it
  NXNetworkEventBadPassword,      ///< It couldn't join, as the password's wrong
  NXNetworkEventNotFound,         ///< It couldn't join, as the network wasn't found
  NXNetworkEventError,            ///< Something else went wrong
} NXNetworkEventType;

/**
 * @brief What a network interface sends its target: what happened, and the network
 * it happened to, if there is one.
 * @ingroup Network
 *
 * An event can't change, so any number of threads can use it at once.
 *
 * \headerfile NXNetworkEvent.h Network/Network.h
 */
@interface NXNetworkEvent : NXObject {
@private
  id _source;                   ///< What sent it, which is retained
  NXNetworkEventType _type;     ///< What happened
  NXWirelessNetwork *_network;  ///< The network, or nil
}

/**
 * @brief Returns what sent it, the NXNetworkInterface.
 */
- (id)source;

/**
 * @brief Returns what happened.
 */
- (NXNetworkEventType)type;

/**
 * @brief Returns the network it happened to, or nil, as when a scan's done.
 */
- (NXWirelessNetwork *)network;

@end
