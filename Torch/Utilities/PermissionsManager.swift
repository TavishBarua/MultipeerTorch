import AVFoundation
import Foundation

/// Manages camera and microphone permissions
@MainActor
final class PermissionsManager: ObservableObject {
    @Published private(set) var cameraPermission: PermissionStatus = .notDetermined
    @Published private(set) var microphonePermission: PermissionStatus = .notDetermined

    init() {
        updatePermissionStatuses()
    }

    // MARK: - Permission Status

    enum PermissionStatus {
        case notDetermined
        case granted
        case denied
        case restricted

        var isGranted: Bool {
            self == .granted
        }
    }

    func updatePermissionStatuses() {
        cameraPermission = checkCameraPermission()
        microphonePermission = checkMicrophonePermission()
    }

    private func checkCameraPermission() -> PermissionStatus {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            return .granted
        case .denied:
            return .denied
        case .restricted:
            return .restricted
        case .notDetermined:
            return .notDetermined
        @unknown default:
            return .notDetermined
        }
    }

    private func checkMicrophonePermission() -> PermissionStatus {
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .authorized:
            return .granted
        case .denied:
            return .denied
        case .restricted:
            return .restricted
        case .notDetermined:
            return .notDetermined
        @unknown default:
            return .notDetermined
        }
    }

    // MARK: - Request Permissions

    func requestCameraPermission() async -> Bool {
        let granted = await AVCaptureDevice.requestAccess(for: .video)
        updatePermissionStatuses()
        return granted
    }

    func requestMicrophonePermission() async -> Bool {
        let granted = await AVCaptureDevice.requestAccess(for: .audio)
        updatePermissionStatuses()
        return granted
    }

    /// Request all necessary permissions based on features needed
    func requestAllPermissions() async {
        // Camera permission (for torch)
        if cameraPermission == .notDetermined {
            _ = await requestCameraPermission()
        }

        // Microphone permission (for beat sync)
        if microphonePermission == .notDetermined {
            _ = await requestMicrophonePermission()
        }
    }
}
