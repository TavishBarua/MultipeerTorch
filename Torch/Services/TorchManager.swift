import AVFoundation
import Foundation

/// Manages AVCaptureDevice torch hardware
/// Handles safe enable/disable, brightness control, and thermal protection
@MainActor
final class TorchManager: ObservableObject {
    private var device: AVCaptureDevice?
    private var safetyTimer: Task<Void, Never>?
    private let maxContinuousMinutes: TimeInterval = 10 * 60 // 10 min safety timeout

    @Published private(set) var isAvailable: Bool = false
    @Published private(set) var currentBrightness: Float = 1.0

    init() {
        setupDevice()
    }

    // MARK: - Setup

    private func setupDevice() {
        // Get back camera (has torch)
        device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back)
        isAvailable = device?.hasTorch ?? false
    }

    // MARK: - Torch Control

    /// Turn torch on with specified brightness
    func turnOn(brightness: Float = 1.0) async throws {
        guard let device = device, device.hasTorch else {
            throw TorchError.hardwareUnavailable
        }

        let clampedBrightness = min(max(brightness, 0.01), 1.0) // 0.01-1.0 range

        do {
            try device.lockForConfiguration()
            defer { device.unlockForConfiguration() }

            try device.setTorchModeOn(level: clampedBrightness)
            currentBrightness = clampedBrightness

            // Start safety timer
            startSafetyTimer()

        } catch {
            throw TorchError.configurationFailed(error)
        }
    }

    /// Turn torch off
    func turnOff() async {
        guard let device = device, device.hasTorch else { return }

        cancelSafetyTimer()

        do {
            try device.lockForConfiguration()
            defer { device.unlockForConfiguration() }

            device.torchMode = .off
        } catch {
            print("⚠️ Failed to turn off torch: \(error)")
        }
    }

    /// Update brightness without turning off
    func setBrightness(_ level: Float) async throws {
        guard let device = device, device.hasTorch, device.torchMode == .on else {
            return
        }

        let clampedLevel = min(max(level, 0.01), 1.0)

        do {
            try device.lockForConfiguration()
            defer { device.unlockForConfiguration() }

            try device.setTorchModeOn(level: clampedLevel)
            currentBrightness = clampedLevel
        } catch {
            throw TorchError.configurationFailed(error)
        }
    }

    /// Check if torch is currently on
    var isTorchOn: Bool {
        device?.torchMode == .on
    }

    // MARK: - Safety Timer

    /// Auto-shutoff after prolonged use (thermal protection)
    private func startSafetyTimer() {
        cancelSafetyTimer()

        safetyTimer = Task {
            try? await Task.sleep(for: .seconds(maxContinuousMinutes))
            if !Task.isCancelled {
                await turnOff()
                print("🛡️ Safety timeout: Torch auto-disabled after 10 minutes")
            }
        }
    }

    private func cancelSafetyTimer() {
        safetyTimer?.cancel()
        safetyTimer = nil
    }

    // MARK: - Cleanup

    deinit {
        // Synchronous cleanup - must turn off torch on deinit
        guard let device = device, device.hasTorch, device.torchMode == .on else { return }

        try? device.lockForConfiguration()
        device.torchMode = .off
        device.unlockForConfiguration()
    }
}

// MARK: - Errors

enum TorchError: LocalizedError {
    case hardwareUnavailable
    case configurationFailed(Error)

    var errorDescription: String? {
        switch self {
        case .hardwareUnavailable:
            return "Torch is not available on this device"
        case .configurationFailed(let error):
            return "Failed to configure torch: \(error.localizedDescription)"
        }
    }
}
