import Foundation

/// Messages sent between devices for state synchronization
enum SyncMessage: Codable {
    case torchState(TorchSyncState)
    case roleAssignment(DeviceRole)
    case beatPulse(timestamp: Date)

    /// State to sync across devices
    struct TorchSyncState: Codable {
        let isOn: Bool
        let brightness: Float
        let mode: TorchMode
        let strobeFrequency: Double
        let timestamp: Date
    }

    /// Device role in the sync session
    enum DeviceRole: String, Codable {
        case leader   // Controls the group
        case follower // Mirrors leader's state
    }
}

/// Peer device information
struct PeerDevice: Identifiable, Hashable {
    let id: String
    let displayName: String
    let role: SyncMessage.DeviceRole
    let isConnected: Bool

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: PeerDevice, rhs: PeerDevice) -> Bool {
        lhs.id == rhs.id
    }
}
