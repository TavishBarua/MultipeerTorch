import Foundation

/// State for multi-device synchronization
struct MultipeerState {
    var isEnabled: Bool = false
    var myRole: SyncMessage.DeviceRole = .leader
    var connectedPeers: [PeerDevice] = []
    var isAdvertising: Bool = false
    var isBrowsing: Bool = false

    var isLeader: Bool {
        myRole == .leader
    }

    var isFollower: Bool {
        myRole == .follower
    }

    var hasConnectedPeers: Bool {
        !connectedPeers.isEmpty
    }

    var peerCount: Int {
        connectedPeers.count
    }
}
