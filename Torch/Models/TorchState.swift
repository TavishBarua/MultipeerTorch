import Foundation

/// Represents the current state of the torch system
struct TorchState {
    var isOn: Bool = false
    var brightness: Float = 1.0 // 0.0 - 1.0
    var mode: TorchMode = .normal
    var strobeFrequency: Double = 10.0 // Hz (1-30)
    var isTorchAvailable: Bool = false
    var permissionGranted: Bool = false
    var errorMessage: String?

    var canOperate: Bool {
        isTorchAvailable && permissionGranted && errorMessage == nil
    }
}
