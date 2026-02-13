import Foundation
import MultipeerConnectivity

/// Manages peer-to-peer connectivity and state synchronization
@MainActor
final class MultipeerManager: NSObject, ObservableObject {
    // Published state
    @Published private(set) var state = MultipeerState()

    // Multipeer components
    private var peerID: MCPeerID
    private var session: MCSession
    private var advertiser: MCNearbyServiceAdvertiser?
    private var browser: MCNearbyServiceBrowser?

    // Service type (must be 15 characters or less, lowercase, alphanumeric + hyphen)
    private let serviceType = "torch-sync"

    // Callbacks
    var onStateReceived: ((SyncMessage.TorchSyncState) -> Void)?
    var onBeatPulse: (() -> Void)?

    override init() {
        // Create unique peer ID based on device name
        let deviceName = UIDevice.current.name
        self.peerID = MCPeerID(displayName: deviceName)

        // Create session
        self.session = MCSession(
            peer: peerID,
            securityIdentity: nil,
            encryptionPreference: .none // .required for production
        )

        super.init()

        session.delegate = self
    }

    // MARK: - Session Control

    func startHosting() {
        guard !state.isAdvertising else { return }

        state.myRole = .leader
        state.isEnabled = true

        // Advertise as available peer
        advertiser = MCNearbyServiceAdvertiser(
            peer: peerID,
            discoveryInfo: ["role": "leader"],
            serviceType: serviceType
        )
        advertiser?.delegate = self
        advertiser?.startAdvertisingPeer()

        state.isAdvertising = true
        print("🎯 Started hosting as leader: \(peerID.displayName)")
    }

    func joinSession() {
        guard !state.isBrowsing else { return }

        state.myRole = .follower
        state.isEnabled = true

        // Browse for available peers
        browser = MCNearbyServiceBrowser(peer: peerID, serviceType: serviceType)
        browser?.delegate = self
        browser?.startBrowsingForPeers()

        state.isBrowsing = true
        print("🔍 Started browsing for sessions")
    }

    func stopSession() {
        advertiser?.stopAdvertisingPeer()
        browser?.stopBrowsingForPeers()
        session.disconnect()

        state.isAdvertising = false
        state.isBrowsing = false
        state.isEnabled = false
        state.connectedPeers.removeAll()

        print("🛑 Stopped session")
    }

    func disconnect() {
        stopSession()
    }

    // MARK: - State Synchronization

    func broadcastTorchState(_ torchState: TorchState) {
        guard state.isLeader && state.hasConnectedPeers else { return }

        let syncState = SyncMessage.TorchSyncState(
            isOn: torchState.isOn,
            brightness: torchState.brightness,
            mode: torchState.mode,
            strobeFrequency: torchState.strobeFrequency,
            timestamp: Date()
        )

        let message = SyncMessage.torchState(syncState)
        sendMessage(message)
    }

    func broadcastBeatPulse() {
        guard state.isLeader && state.hasConnectedPeers else { return }

        let message = SyncMessage.beatPulse(timestamp: Date())
        sendMessage(message)
    }

    private func sendMessage(_ message: SyncMessage) {
        guard !session.connectedPeers.isEmpty else { return }

        do {
            let data = try JSONEncoder().encode(message)
            try session.send(data, toPeers: session.connectedPeers, with: .reliable)
        } catch {
            print("❌ Failed to send message: \(error)")
        }
    }

    // MARK: - Helpers

    private func updateConnectedPeers() {
        state.connectedPeers = session.connectedPeers.map { peer in
            PeerDevice(
                id: peer.displayName,
                displayName: peer.displayName,
                role: .follower, // Only followers connect to leader
                isConnected: true
            )
        }
    }
}

// MARK: - MCSessionDelegate

extension MultipeerManager: MCSessionDelegate {
    nonisolated func session(_ session: MCSession, peer peerID: MCPeerID, didChange state: MCSessionState) {
        Task { @MainActor in
            switch state {
            case .connected:
                print("✅ Connected to: \(peerID.displayName)")
                updateConnectedPeers()

            case .connecting:
                print("🔄 Connecting to: \(peerID.displayName)")

            case .notConnected:
                print("❌ Disconnected from: \(peerID.displayName)")
                updateConnectedPeers()

            @unknown default:
                break
            }
        }
    }

    nonisolated func session(_ session: MCSession, didReceive data: Data, fromPeer peerID: MCPeerID) {
        Task { @MainActor in
            do {
                let message = try JSONDecoder().decode(SyncMessage.self, from: data)

                switch message {
                case .torchState(let syncState):
                    print("📥 Received torch state from: \(peerID.displayName)")
                    onStateReceived?(syncState)

                case .beatPulse:
                    print("🎵 Received beat pulse from: \(peerID.displayName)")
                    onBeatPulse?()

                case .roleAssignment:
                    // Future: Handle role changes
                    break
                }
            } catch {
                print("❌ Failed to decode message: \(error)")
            }
        }
    }

    nonisolated func session(_ session: MCSession, didReceive stream: InputStream, withName streamName: String, fromPeer peerID: MCPeerID) {
        // Not used
    }

    nonisolated func session(_ session: MCSession, didStartReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, with progress: Progress) {
        // Not used
    }

    nonisolated func session(_ session: MCSession, didFinishReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, at localURL: URL?, withError error: Error?) {
        // Not used
    }
}

// MARK: - MCNearbyServiceAdvertiserDelegate

extension MultipeerManager: MCNearbyServiceAdvertiserDelegate {
    nonisolated func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didReceiveInvitationFromPeer peerID: MCPeerID, withContext context: Data?, invitationHandler: @escaping (Bool, MCSession?) -> Void) {
        Task { @MainActor in
            print("📨 Received invitation from: \(peerID.displayName)")
            // Auto-accept invitations when hosting
            invitationHandler(true, session)
        }
    }

    nonisolated func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didNotStartAdvertisingPeer error: Error) {
        Task { @MainActor in
            print("❌ Failed to start advertising: \(error)")
        }
    }
}

// MARK: - MCNearbyServiceBrowserDelegate

extension MultipeerManager: MCNearbyServiceBrowserDelegate {
    nonisolated func browser(_ browser: MCNearbyServiceBrowser, foundPeer peerID: MCPeerID, withDiscoveryInfo info: [String : String]?) {
        Task { @MainActor in
            print("🔍 Found peer: \(peerID.displayName)")

            // Auto-invite when browsing (follower mode)
            if state.isFollower {
                browser.invitePeer(peerID, to: session, withContext: nil, timeout: 30)
            }
        }
    }

    nonisolated func browser(_ browser: MCNearbyServiceBrowser, lostPeer peerID: MCPeerID) {
        Task { @MainActor in
            print("👋 Lost peer: \(peerID.displayName)")
        }
    }

    nonisolated func browser(_ browser: MCNearbyServiceBrowser, didNotStartBrowsingForPeers error: Error) {
        Task { @MainActor in
            print("❌ Failed to start browsing: \(error)")
        }
    }
}
