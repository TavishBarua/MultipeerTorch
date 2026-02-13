import SwiftUI

struct MultiDeviceView: View {
    @ObservedObject var multipeerManager: MultipeerManager
    @Environment(\.dismiss) private var dismiss
    let isOn: Bool

    var body: some View {
        NavigationView {
            ZStack {
                (isOn ? Color.white : Color.black)
                    .ignoresSafeArea()

                VStack(spacing: 24) {
                    // Session type selection
                    if !multipeerManager.state.isEnabled {
                        SessionTypeSelector(
                            isOn: isOn,
                            onHost: {
                                multipeerManager.startHosting()
                            },
                            onJoin: {
                                multipeerManager.joinSession()
                            }
                        )
                    } else {
                        // Active session view
                        ActiveSessionView(
                            multipeerManager: multipeerManager,
                            isOn: isOn,
                            onDisconnect: {
                                multipeerManager.stopSession()
                            }
                        )
                    }

                    Spacer()
                }
                .padding()
            }
            .navigationTitle("Multi-Device")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundColor(isOn ? .black : .white)
                }
            }
            .toolbarColorScheme(isOn ? .light : .dark, for: .navigationBar)
        }
        .preferredColorScheme(isOn ? .light : .dark)
    }
}

// MARK: - Session Type Selector

struct SessionTypeSelector: View {
    let isOn: Bool
    let onHost: () -> Void
    let onJoin: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            Text("Choose Mode")
                .font(.title2.bold())
                .foregroundColor(isOn ? .black : .white)

            VStack(spacing: 16) {
                // Host button
                Button(action: onHost) {
                    HStack {
                        Image(systemName: "wifi.circle.fill")
                            .font(.title2)

                        VStack(alignment: .leading, spacing: 4) {
                            Text("Host Session")
                                .font(.headline)
                            Text("Control all connected devices")
                                .font(.caption)
                                .foregroundColor(isOn ? .black.opacity(0.7) : .white.opacity(0.7))
                        }

                        Spacer()

                        Image(systemName: "chevron.right")
                            .foregroundColor(isOn ? .black.opacity(0.3) : .white.opacity(0.3))
                    }
                    .foregroundColor(isOn ? .black : .white)
                    .padding()
                    .background(Color.blue.opacity(0.2))
                    .cornerRadius(12)
                }

                // Join button
                Button(action: onJoin) {
                    HStack {
                        Image(systemName: "antenna.radiowaves.left.and.right.circle.fill")
                            .font(.title2)

                        VStack(alignment: .leading, spacing: 4) {
                            Text("Join Session")
                                .font(.headline)
                            Text("Mirror the host's torch")
                                .font(.caption)
                                .foregroundColor(isOn ? .black.opacity(0.7) : .white.opacity(0.7))
                        }

                        Spacer()

                        Image(systemName: "chevron.right")
                            .foregroundColor(isOn ? .black.opacity(0.3) : .white.opacity(0.3))
                    }
                    .foregroundColor(isOn ? .black : .white)
                    .padding()
                    .background(Color.green.opacity(0.2))
                    .cornerRadius(12)
                }
            }

            Text("All devices must be on the same Wi-Fi network")
                .font(.caption)
                .foregroundColor(isOn ? .black.opacity(0.5) : .white.opacity(0.5))
                .multilineTextAlignment(.center)
                .padding(.top)
        }
    }
}

// MARK: - Active Session View

struct ActiveSessionView: View {
    @ObservedObject var multipeerManager: MultipeerManager
    let isOn: Bool
    let onDisconnect: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            // Role indicator
            RoleIndicator(
                role: multipeerManager.state.myRole,
                isOn: isOn
            )

            // Connected peers
            PeerListView(
                peers: multipeerManager.state.connectedPeers,
                isOn: isOn
            )

            // Disconnect button
            Button(action: onDisconnect) {
                HStack {
                    Image(systemName: "xmark.circle.fill")
                    Text("Disconnect")
                        .font(.headline)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .foregroundColor(.white)
                .background(Color.red)
                .cornerRadius(12)
            }
        }
    }
}

// MARK: - Role Indicator

struct RoleIndicator: View {
    let role: SyncMessage.DeviceRole
    let isOn: Bool

    var body: some View {
        HStack {
            Image(systemName: role == .leader ? "crown.fill" : "person.fill")
                .font(.title2)
                .foregroundColor(role == .leader ? .yellow : .blue)

            VStack(alignment: .leading, spacing: 4) {
                Text(role == .leader ? "Leader" : "Follower")
                    .font(.headline)
                    .foregroundColor(isOn ? .black : .white)

                Text(role == .leader ? "You control all devices" : "Mirroring leader's torch")
                    .font(.caption)
                    .foregroundColor(isOn ? .black.opacity(0.7) : .white.opacity(0.7))
            }

            Spacer()
        }
        .padding()
        .background((isOn ? Color.black : Color.white).opacity(0.1))
        .cornerRadius(12)
    }
}

// MARK: - Peer List View

struct PeerListView: View {
    let peers: [PeerDevice]
    let isOn: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Connected Devices (\(peers.count))")
                .font(.headline)
                .foregroundColor(isOn ? .black : .white)

            if peers.isEmpty {
                HStack {
                    Image(systemName: "antenna.radiowaves.left.and.right")
                        .font(.title3)
                        .foregroundColor(isOn ? .black.opacity(0.5) : .white.opacity(0.5))

                    Text("Searching for devices...")
                        .foregroundColor(isOn ? .black.opacity(0.5) : .white.opacity(0.5))
                }
                .frame(maxWidth: .infinity)
                .padding()
            } else {
                ForEach(peers) { peer in
                    PeerRow(peer: peer, isOn: isOn)
                }
            }
        }
        .padding()
        .background((isOn ? Color.black : Color.white).opacity(0.05))
        .cornerRadius(12)
    }
}

// MARK: - Peer Row

struct PeerRow: View {
    let peer: PeerDevice
    let isOn: Bool

    var body: some View {
        HStack {
            Circle()
                .fill(peer.isConnected ? Color.green : Color.gray)
                .frame(width: 8, height: 8)

            Text(peer.displayName)
                .foregroundColor(isOn ? .black : .white)

            Spacer()

            Text(peer.role.rawValue.capitalized)
                .font(.caption)
                .foregroundColor(isOn ? .black.opacity(0.5) : .white.opacity(0.5))
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    MultiDeviceView(
        multipeerManager: MultipeerManager(),
        isOn: false
    )
}
