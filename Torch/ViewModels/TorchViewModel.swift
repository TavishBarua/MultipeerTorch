import Foundation
import SwiftUI

/// Main business logic orchestrator
/// Coordinates TorchManager, AudioBeatDetector, and UI state
@MainActor
final class TorchViewModel: ObservableObject {
    // Services
    private let torchManager = TorchManager()
    let beatDetector = AudioBeatDetector() // Exposed for UI to observe
    let permissionsManager = PermissionsManager()
    let multipeerManager = MultipeerManager() // Exposed for UI to observe

    // UI State
    @Published var state = TorchState()

    // Pattern engines
    private var strobeTask: Task<Void, Never>?
    private var sosTask: Task<Void, Never>?
    private var beatSyncTask: Task<Void, Never>?

    init() {
        setupBeatDetection()
        setupMultipeer()
        updateAvailability()
    }

    // MARK: - Setup

    private func setupBeatDetection() {
        // Legacy callback - no longer used for flashing, but keep for compatibility
        beatDetector.onBeatDetected = { [weak self] in
            guard let self = self else { return }
            // Broadcast beat pulse to connected devices if leader
            Task { @MainActor in
                if self.multipeerManager.state.isLeader {
                    self.multipeerManager.broadcastBeatPulse()
                }
            }
        }
    }

    private func setupMultipeer() {
        // Handle received state from leader
        multipeerManager.onStateReceived = { [weak self] syncState in
            guard let self = self else { return }
            Task { @MainActor in
                // Only followers apply received state
                guard self.multipeerManager.state.isFollower else { return }

                // Apply received state
                self.state.brightness = syncState.brightness
                self.state.strobeFrequency = syncState.strobeFrequency

                // Mode change
                if self.state.mode != syncState.mode {
                    await self.setMode(syncState.mode, fromSync: true)
                }

                // Torch state
                if syncState.isOn && !self.state.isOn {
                    await self.turnOn(fromSync: true)
                } else if !syncState.isOn && self.state.isOn {
                    await self.turnOff(fromSync: true)
                } else if syncState.isOn {
                    // Update brightness if torch is already on
                    await self.setBrightness(syncState.brightness, fromSync: true)
                }
            }
        }

        // Handle beat pulse from leader
        multipeerManager.onBeatPulse = { [weak self] in
            guard let self = self else { return }
            Task { @MainActor in
                // Flash on beat if in beat sync mode and follower
                guard self.multipeerManager.state.isFollower && self.state.mode == .beatSync else { return }
                // Beat pulse triggers already handled by beatDetector callback
            }
        }
    }

    private func updateAvailability() {
        state.isTorchAvailable = torchManager.isAvailable
        state.permissionGranted = permissionsManager.cameraPermission.isGranted
    }

    // MARK: - Permissions

    func requestPermissions() async {
        await permissionsManager.requestAllPermissions()
        updateAvailability()

        if !permissionsManager.cameraPermission.isGranted {
            state.errorMessage = "Camera permission required for flashlight"
        } else {
            state.errorMessage = nil
        }
    }

    // MARK: - Torch Control

    func toggleTorch() async {
        if state.isOn {
            await turnOff()
        } else {
            await turnOn()
        }
    }

    func turnOn(fromSync: Bool = false) async {
        guard state.canOperate else {
            if !state.permissionGranted {
                await requestPermissions()
            }
            return
        }

        do {
            try await torchManager.turnOn(brightness: state.brightness)
            state.isOn = true
            state.errorMessage = nil

            HapticManager.shared.medium()

            // Start mode-specific engines
            await activateCurrentMode()

            // Broadcast state if leader (and not from sync)
            if !fromSync && multipeerManager.state.isLeader {
                multipeerManager.broadcastTorchState(state)
            }

        } catch {
            state.errorMessage = error.localizedDescription
            HapticManager.shared.error()
        }
    }

    func turnOff(fromSync: Bool = false) async {
        await torchManager.turnOff()
        state.isOn = false

        stopAllPatterns()
        HapticManager.shared.light()

        // Broadcast state if leader (and not from sync)
        if !fromSync && multipeerManager.state.isLeader {
            multipeerManager.broadcastTorchState(state)
        }
    }

    func setBrightness(_ level: Float, fromSync: Bool = false) async {
        state.brightness = level

        if state.isOn && state.mode == .normal {
            try? await torchManager.setBrightness(level)
        }

        // Broadcast state if leader (and not from sync)
        if !fromSync && multipeerManager.state.isLeader {
            multipeerManager.broadcastTorchState(state)
        }
    }

    // MARK: - Mode Control

    func setMode(_ mode: TorchMode, fromSync: Bool = false) async {
        let wasOn = state.isOn
        state.mode = mode

        HapticManager.shared.selection()

        // Restart if already on
        if wasOn {
            await turnOff(fromSync: fromSync)
            try? await Task.sleep(for: .milliseconds(50))
            await turnOn(fromSync: fromSync)
        }

        // Broadcast state if leader (and not from sync)
        if !fromSync && multipeerManager.state.isLeader {
            multipeerManager.broadcastTorchState(state)
        }
    }

    func setStrobeFrequency(_ frequency: Double) {
        state.strobeFrequency = frequency

        // Restart strobe if active
        if state.isOn && state.mode == .strobe {
            Task {
                await activateCurrentMode()
            }
        }

        // Broadcast state if leader
        if multipeerManager.state.isLeader {
            multipeerManager.broadcastTorchState(state)
        }
    }

    // MARK: - Mode Activation

    private func activateCurrentMode() async {
        stopAllPatterns()

        switch state.mode {
        case .normal:
            break // Just steady torch

        case .strobe:
            await startStrobe()

        case .sos:
            await startSOS()

        case .beatSync:
            await startBeatSync()
        }
    }

    // MARK: - Strobe Pattern

    private func startStrobe() async {
        strobeTask?.cancel()

        let interval = 1.0 / state.strobeFrequency // Convert Hz to seconds
        let onDuration = interval * 0.5 // 50% duty cycle

        strobeTask = Task {
            while !Task.isCancelled {
                try? await torchManager.turnOn(brightness: state.brightness)
                try? await Task.sleep(for: .seconds(onDuration))

                await torchManager.turnOff()
                try? await Task.sleep(for: .seconds(interval - onDuration))
            }
        }
    }

    // MARK: - SOS Pattern

    /// SOS: ... --- ... (3 short, 3 long, 3 short)
    private func startSOS() async {
        sosTask?.cancel()

        let dot: TimeInterval = 0.2
        let dash: TimeInterval = 0.6
        let symbolGap: TimeInterval = 0.2
        let letterGap: TimeInterval = 0.6
        let wordGap: TimeInterval = 1.4

        sosTask = Task {
            while !Task.isCancelled {
                // S (...)
                for _ in 0..<3 {
                    try? await torchManager.turnOn(brightness: state.brightness)
                    try? await Task.sleep(for: .seconds(dot))
                    await torchManager.turnOff()
                    try? await Task.sleep(for: .seconds(symbolGap))
                }

                try? await Task.sleep(for: .seconds(letterGap - symbolGap))

                // O (---)
                for _ in 0..<3 {
                    try? await torchManager.turnOn(brightness: state.brightness)
                    try? await Task.sleep(for: .seconds(dash))
                    await torchManager.turnOff()
                    try? await Task.sleep(for: .seconds(symbolGap))
                }

                try? await Task.sleep(for: .seconds(letterGap - symbolGap))

                // S (...)
                for _ in 0..<3 {
                    try? await torchManager.turnOn(brightness: state.brightness)
                    try? await Task.sleep(for: .seconds(dot))
                    await torchManager.turnOff()
                    try? await Task.sleep(for: .seconds(symbolGap))
                }

                // Word gap before repeat
                try? await Task.sleep(for: .seconds(wordGap))
            }
        }
    }

    // MARK: - Beat Sync

    private func startBeatSync() async {
        // Check/request microphone permission
        if !permissionsManager.microphonePermission.isGranted {
            let granted = await permissionsManager.requestMicrophonePermission()
            if !granted {
                state.errorMessage = "Microphone permission required for beat sync"
                await turnOff()
                return
            }
        }

        // Keep torch on at baseline brightness for beat mode
        try? await torchManager.turnOn(brightness: 0.1)

        // Start listening for beats
        do {
            try await beatDetector.startListening()
        } catch {
            state.errorMessage = "Failed to start audio: \(error.localizedDescription)"
            await turnOff()
            return
        }

        // Start continuous brightness update loop that follows bass energy
        beatSyncTask?.cancel()
        beatSyncTask = Task {
            var currentBrightness: Float = 0.01
            let attackSpeed: Float = 0.8  // Fast rise (80% of the way instantly)
            let decaySpeed: Float = 0.3   // Slower fall (30% of the way per frame)

            while !Task.isCancelled && state.isOn && state.mode == .beatSync {
                // Get target brightness from bass detector
                let targetBrightness = beatDetector.normalizedBassLevel

                // Fast attack, slow decay for punchy flashes
                if targetBrightness > currentBrightness {
                    // Rising - jump up quickly (attack)
                    currentBrightness = currentBrightness + (targetBrightness - currentBrightness) * attackSpeed
                } else {
                    // Falling - decay slowly to keep torch visible between beats
                    currentBrightness = currentBrightness + (targetBrightness - currentBrightness) * decaySpeed
                }

                // Ensure minimum brightness
                currentBrightness = max(0.01, currentBrightness)

                try? await torchManager.setBrightness(currentBrightness)

                // Update every ~20ms (50 FPS)
                try? await Task.sleep(for: .milliseconds(20))
            }
        }
    }

    // MARK: - Cleanup

    private func stopAllPatterns() {
        strobeTask?.cancel()
        strobeTask = nil

        sosTask?.cancel()
        sosTask = nil

        beatSyncTask?.cancel()
        beatSyncTask = nil

        beatDetector.stopListening()
    }

    deinit {
        // Cancel async tasks - audio engine cleanup happens in AudioBeatDetector deinit
        strobeTask?.cancel()
        sosTask?.cancel()
        beatSyncTask?.cancel()
    }
}
