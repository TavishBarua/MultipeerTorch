import SwiftUI

struct ControlsView: View {
    let brightness: Float
    let strobeFrequency: Double
    let mode: TorchMode
    let isOn: Bool
    let beatDetector: AudioBeatDetector?
    let onBrightnessChange: (Float) -> Void
    let onFrequencyChange: (Double) -> Void

    var body: some View {
        VStack(spacing: 20) {
            // Brightness slider (all modes)
            if mode != .beatSync {
                SliderControl(
                    title: "Brightness",
                    value: Binding(
                        get: { Double(brightness) },
                        set: { onBrightnessChange(Float($0)) }
                    ),
                    range: 0.01...1.0,
                    displayValue: "\(Int(brightness * 100))%",
                    isOn: isOn
                )
            }

            // Strobe frequency slider (strobe mode only)
            if mode == .strobe {
                SliderControl(
                    title: "Frequency",
                    value: Binding(
                        get: { strobeFrequency },
                        set: { onFrequencyChange($0) }
                    ),
                    range: 1.0...30.0,
                    displayValue: "\(Int(strobeFrequency)) Hz",
                    isOn: isOn
                )
            }

            // Beat sync indicator
            if mode == .beatSync, let detector = beatDetector {
                BeatSyncIndicator(beatDetector: detector, isOn: isOn)
            }
        }
        .padding(.horizontal)
    }
}

// MARK: - Slider Control

struct SliderControl: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let displayValue: String
    let isOn: Bool

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Text(title)
                    .font(.subheadline)
                    .foregroundColor(isOn ? .black.opacity(0.7) : .white.opacity(0.8))

                Spacer()

                Text(displayValue)
                    .font(.subheadline.monospacedDigit())
                    .foregroundColor(isOn ? .black : .white)
            }

            Slider(value: $value, in: range)
                .tint(.blue)
        }
    }
}

// MARK: - Beat Sync Indicator

struct BeatSyncIndicator: View {
    @ObservedObject var beatDetector: AudioBeatDetector
    let isOn: Bool

    var body: some View {
        VStack(spacing: 12) {
            // Beat flash indicator
            HStack {
                Circle()
                    .fill(beatDetector.lastBeatDetected != nil ? Color.red : Color.green)
                    .frame(width: 12, height: 12)
                    .animation(.easeInOut(duration: 0.1), value: beatDetector.lastBeatDetected)

                Text(beatDetector.lastBeatDetected != nil ? "BEAT!" : "Listening...")
                    .font(.headline)
                    .foregroundColor(isOn ? .black : .white)
                    .animation(.none, value: beatDetector.lastBeatDetected)
            }

            // Energy levels
            VStack(spacing: 4) {
                HStack {
                    Text("Bass:")
                        .font(.caption.monospacedDigit())
                        .foregroundColor(isOn ? .black.opacity(0.7) : .white.opacity(0.7))
                    Spacer()
                    Text(String(format: "%.3f", beatDetector.currentBassEnergy))
                        .font(.caption.monospacedDigit())
                        .foregroundColor(isOn ? .blue : .cyan)
                }

                HStack {
                    Text("Threshold:")
                        .font(.caption.monospacedDigit())
                        .foregroundColor(isOn ? .black.opacity(0.7) : .white.opacity(0.7))
                    Spacer()
                    Text(String(format: "%.3f", beatDetector.currentThreshold))
                        .font(.caption.monospacedDigit())
                        .foregroundColor(.orange)
                }

                // Visual bar showing bass vs threshold
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        // Background
                        Rectangle()
                            .fill(isOn ? Color.black.opacity(0.1) : Color.white.opacity(0.1))
                            .frame(height: 8)

                        // Threshold line
                        Rectangle()
                            .fill(Color.orange)
                            .frame(width: 2, height: 12)
                            .offset(x: min(CGFloat(beatDetector.currentThreshold) * geometry.size.width * 5, geometry.size.width))

                        // Bass energy bar
                        Rectangle()
                            .fill(beatDetector.currentBassEnergy > beatDetector.currentThreshold ? Color.red : (isOn ? Color.blue : Color.cyan))
                            .frame(width: min(CGFloat(beatDetector.currentBassEnergy) * geometry.size.width * 5, geometry.size.width), height: 8)
                            .animation(.easeOut(duration: 0.05), value: beatDetector.currentBassEnergy)
                    }
                }
                .frame(height: 12)
            }

            Text("Play music near the mic")
                .font(.caption2)
                .foregroundColor(isOn ? .black.opacity(0.5) : .white.opacity(0.5))
        }
        .padding()
        .background(isOn ? Color.green.opacity(0.15) : Color.green.opacity(0.2))
        .cornerRadius(10)
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()

        VStack {
            ControlsView(
                brightness: 0.8,
                strobeFrequency: 10,
                mode: .strobe,
                isOn: false,
                beatDetector: nil,
                onBrightnessChange: { _ in },
                onFrequencyChange: { _ in }
            )

            ControlsView(
                brightness: 0.8,
                strobeFrequency: 10,
                mode: .beatSync,
                isOn: false,
                beatDetector: AudioBeatDetector(),
                onBrightnessChange: { _ in },
                onFrequencyChange: { _ in }
            )
        }
    }
}
