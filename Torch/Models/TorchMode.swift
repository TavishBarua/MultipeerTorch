import Foundation

/// Torch operation modes
enum TorchMode: String, CaseIterable, Identifiable {
    case normal = "Normal"
    case strobe = "Strobe"
    case sos = "SOS"
    case beatSync = "Beat Sync"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .normal:
            return "flashlight.on.fill"
        case .strobe:
            return "bolt.fill"
        case .sos:
            return "exclamationmark.triangle.fill"
        case .beatSync:
            return "waveform"
        }
    }

    var description: String {
        switch self {
        case .normal:
            return "Steady flashlight"
        case .strobe:
            return "Adjustable frequency blink"
        case .sos:
            return "SOS distress pattern"
        case .beatSync:
            return "Sync to music beat"
        }
    }
}
