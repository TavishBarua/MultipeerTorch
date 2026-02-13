import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = TorchViewModel()
    @State private var showingMultiDevice = false

    var body: some View {
        ZStack {
            // Background - bright when torch is on
            backgroundColor
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 0.3), value: viewModel.state.isOn)

            VStack(spacing: 40) {
                // Multi-device button
                HStack {
                    Spacer()

                    Button(action: { showingMultiDevice = true }) {
                        HStack(spacing: 8) {
                            Image(systemName: viewModel.multipeerManager.state.isEnabled ? "wifi.circle.fill" : "wifi.circle")
                                .font(.title3)

                            if viewModel.multipeerManager.state.hasConnectedPeers {
                                Text("\(viewModel.multipeerManager.state.peerCount)")
                                    .font(.caption.bold())
                            }
                        }
                        .foregroundColor(viewModel.state.isOn ? .black : .white)
                        .padding(12)
                        .background((viewModel.state.isOn ? Color.black : Color.white).opacity(0.1))
                        .cornerRadius(20)
                    }
                }
                .padding(.horizontal)

                Spacer()

                // Main torch button
                TorchButton(
                    isOn: viewModel.state.isOn,
                    isAvailable: viewModel.state.canOperate
                ) {
                    Task {
                        await viewModel.toggleTorch()
                    }
                }

                // Mode selector
                ModePickerView(
                    selectedMode: viewModel.state.mode,
                    isOn: viewModel.state.isOn,
                    onSelect: { mode in
                        Task {
                            await viewModel.setMode(mode)
                        }
                    }
                )

                // Controls
                ControlsView(
                    brightness: viewModel.state.brightness,
                    strobeFrequency: viewModel.state.strobeFrequency,
                    mode: viewModel.state.mode,
                    isOn: viewModel.state.isOn,
                    beatDetector: viewModel.beatDetector,
                    onBrightnessChange: { brightness in
                        Task {
                            await viewModel.setBrightness(brightness)
                        }
                    },
                    onFrequencyChange: { frequency in
                        viewModel.setStrobeFrequency(frequency)
                    }
                )

                // Error message
                if let error = viewModel.state.errorMessage {
                    ErrorBanner(message: error, isOn: viewModel.state.isOn)
                }

                Spacer()
            }
            .padding()
        }
        .preferredColorScheme(viewModel.state.isOn ? .light : .dark)
        .sheet(isPresented: $showingMultiDevice) {
            MultiDeviceView(
                multipeerManager: viewModel.multipeerManager,
                isOn: viewModel.state.isOn
            )
        }
        .task {
            // Request permissions on launch
            await viewModel.requestPermissions()
        }
    }

    private var backgroundColor: Color {
        if viewModel.state.isOn {
            Color.white
        } else {
            Color.black
        }
    }
}

// MARK: - Torch Button

struct TorchButton: View {
    let isOn: Bool
    let isAvailable: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(isOn ? Color.black : Color.white)
                    .frame(width: 200, height: 200)
                    .shadow(color: isOn ? .clear : .white.opacity(0.3), radius: 20)

                Image(systemName: "flashlight.on.fill")
                    .font(.system(size: 80))
                    .foregroundColor(isOn ? .yellow : .black)
                    .scaleEffect(isOn ? 1.1 : 1.0)
                    .animation(.spring(response: 0.3, dampingFraction: 0.6), value: isOn)
            }
        }
        .disabled(!isAvailable)
        .opacity(isAvailable ? 1.0 : 0.5)
    }
}

// MARK: - Error Banner

struct ErrorBanner: View {
    let message: String
    let isOn: Bool

    var body: some View {
        HStack {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.yellow)

            Text(message)
                .font(.caption)
                .foregroundColor(isOn ? .black : .white)
        }
        .padding()
        .background(Color.red.opacity(0.8))
        .cornerRadius(10)
    }
}

#Preview {
    ContentView()
}
