import AVFoundation
import Accelerate
import Foundation

/// Real-time audio beat detection using microphone input
/// Uses energy-based onset detection with adaptive thresholding
@MainActor
final class AudioBeatDetector: ObservableObject {
    private var audioEngine: AVAudioEngine?
    private var inputNode: AVAudioInputNode?

    @Published private(set) var isListening: Bool = false
    @Published private(set) var currentEnergy: Float = 0.0
    @Published private(set) var currentBassEnergy: Float = 0.0
    @Published private(set) var currentThreshold: Float = 0.0
    @Published private(set) var lastBeatDetected: Date?
    @Published private(set) var normalizedBassLevel: Float = 0.0 // 0.0-1.0 for torch brightness

    // Beat detection parameters
    private var energyHistory: [Float] = []
    private var bassEnergyHistory: [Float] = []
    private let historySize = 43 // ~1 second at 44.1kHz / 1024 samples
    private let beatThresholdMultiplier: Float = 1.6 // Tuned for rock/WWE music
    private var lastBeatTime: Date = .distantPast
    private let minBeatInterval: TimeInterval = 0.35 // ~171 BPM max (more realistic)
    private let maxBeatInterval: TimeInterval = 1.2 // ~50 BPM min

    // Low-pass filter for bass isolation
    private var previousSample: Float = 0.0
    private let bassFilterAlpha: Float = 0.18 // ~280Hz cutoff (wider for rock/mixed music)

    // Minimum energy threshold to ignore quiet ambient noise
    private let minAbsoluteEnergy: Float = 0.03 // Slightly lower for music with softer kicks

    // Beat regularity tracking (to distinguish music from random noise)
    private var recentBeatIntervals: [TimeInterval] = []
    private let maxBeatIntervalsTracked = 5

    // Beat callback
    var onBeatDetected: (() -> Void)?

    // MARK: - Lifecycle

    func startListening() async throws {
        guard !isListening else { return }

        // Setup audio engine
        let engine = AVAudioEngine()
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)

        guard format.sampleRate > 0 else {
            throw AudioError.invalidFormat
        }

        // Install tap for real-time audio processing
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
            Task { @MainActor [weak self] in
                self?.processAudioBuffer(buffer)
            }
        }

        audioEngine = engine
        inputNode = input

        try engine.start()
        isListening = true
    }

    func stopListening() {
        guard isListening else { return }

        inputNode?.removeTap(onBus: 0)
        audioEngine?.stop()
        audioEngine = nil
        inputNode = nil

        isListening = false
        energyHistory.removeAll()
        bassEnergyHistory.removeAll()
        recentBeatIntervals.removeAll()
        currentEnergy = 0.0
        previousSample = 0.0
        lastBeatTime = .distantPast
    }

    // MARK: - Audio Processing

    private func processAudioBuffer(_ buffer: AVAudioPCMBuffer) {
        guard let channelData = buffer.floatChannelData else { return }

        let frameLength = Int(buffer.frameLength)
        let samples = UnsafeBufferPointer(start: channelData[0], count: frameLength)

        // Calculate total RMS energy
        var rms: Float = 0.0
        vDSP_rmsqv(samples.baseAddress!, 1, &rms, vDSP_Length(frameLength))
        currentEnergy = rms

        // Apply simple low-pass filter to isolate bass frequencies
        var bassEnergy: Float = 0.0
        for i in 0..<frameLength {
            let sample = samples[i]
            let filtered = bassFilterAlpha * sample + (1.0 - bassFilterAlpha) * previousSample
            previousSample = filtered
            bassEnergy += filtered * filtered
        }
        bassEnergy = sqrt(bassEnergy / Float(frameLength))

        // Beat detection using bass energy
        detectBeat(energy: bassEnergy, fullEnergy: rms)
    }

    /// Enhanced beat detection using bass energy and adaptive thresholding
    /// Focuses on low-frequency content where kick drums typically live
    private func detectBeat(energy: Float, fullEnergy: Float) {
        bassEnergyHistory.append(energy)
        energyHistory.append(fullEnergy)

        if bassEnergyHistory.count > historySize {
            bassEnergyHistory.removeFirst()
        }
        if energyHistory.count > historySize {
            energyHistory.removeFirst()
        }

        // Need sufficient history
        guard bassEnergyHistory.count >= historySize else { return }

        // Ignore very quiet sounds (ambient noise, silence)
        guard energy > minAbsoluteEnergy else { return }

        // Calculate average and variance for adaptive threshold
        let avgBassEnergy = bassEnergyHistory.reduce(0, +) / Float(bassEnergyHistory.count)

        // Calculate variance for adaptive sensitivity
        let variance = bassEnergyHistory.map { pow($0 - avgBassEnergy, 2) }.reduce(0, +) / Float(bassEnergyHistory.count)
        let stdDev = sqrt(variance)

        // Adaptive threshold based on variance (more dynamic music = higher threshold)
        let adaptiveMultiplier = beatThresholdMultiplier + min(stdDev * 3.0, 0.8)
        let threshold = max(avgBassEnergy * adaptiveMultiplier, minAbsoluteEnergy * 1.5)

        // Publish current values for UI display
        currentBassEnergy = energy
        currentThreshold = threshold

        // Normalize bass energy to 0.0-1.0 range for torch brightness
        // More aggressive mapping for dramatic flashes: 0.01 baseline to 1.0 on peaks
        let minEnergy: Float = 0.03
        let maxEnergy: Float = 0.15  // Lower max for more sensitivity
        let normalizedEnergy = max(0, min(1, (energy - minEnergy) / (maxEnergy - minEnergy)))

        // Apply exponential curve for more dramatic contrast (square the value)
        let exponentialEnergy = normalizedEnergy * normalizedEnergy

        // Nearly off (0.01) when quiet, full brightness (1.0) on peaks
        normalizedBassLevel = 0.01 + (exponentialEnergy * 0.99)

        let now = Date()
        let timeSinceLastBeat = now.timeIntervalSince(lastBeatTime)

        // On first beat, timeSinceLastBeat will be huge (from distantPast)
        let isFirstBeat = lastBeatTime == .distantPast

        // Detect beat: bass energy spike + timing constraints
        // Also require significant increase over average (not just threshold)
        let isSignificantSpike = energy > avgBassEnergy * 1.4 // Must be 40% above average
        let timingOK = isFirstBeat || (timeSinceLastBeat > minBeatInterval && timeSinceLastBeat < maxBeatInterval)

        if energy > threshold && isSignificantSpike && timingOK {
            // Track beat interval for regularity check
            if !isFirstBeat {
                recentBeatIntervals.append(timeSinceLastBeat)
                if recentBeatIntervals.count > maxBeatIntervalsTracked {
                    recentBeatIntervals.removeFirst()
                }
            }

            // Check if beats are reasonably regular (music has rhythm)
            // Skip this check for first few beats
            var isRegular = true
            if recentBeatIntervals.count >= 3 {
                let avgInterval = recentBeatIntervals.reduce(0, +) / Double(recentBeatIntervals.count)
                let variance = recentBeatIntervals.map { pow($0 - avgInterval, 2) }.reduce(0, +) / Double(recentBeatIntervals.count)
                let stdDev = sqrt(variance)

                // If intervals vary too much (stdDev > 35% of average), likely random noise
                // Relaxed from 30% to handle slight tempo variations in rock music
                isRegular = stdDev < (avgInterval * 0.35)

                if !isRegular {
                    print("⚠️ Skipping irregular beat (too random, not music)")
                    return
                }
            }

            lastBeatTime = now
            lastBeatDetected = now
            print("🎵 BEAT! Energy: \(String(format: "%.3f", energy)), Avg: \(String(format: "%.3f", avgBassEnergy)), Threshold: \(String(format: "%.3f", threshold)), Interval: \(String(format: "%.2f", timeSinceLastBeat))s")
            onBeatDetected?()

            // Flash the published value briefly for UI indication
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(100))
                self.lastBeatDetected = nil
            }
        }

        #if DEBUG
        // Debug: Log energy levels every 20 buffers (~0.5 seconds)
        if energyHistory.count % 20 == 0 {
            print("📊 Bass: \(String(format: "%.3f", energy)), Avg: \(String(format: "%.3f", avgBassEnergy)), Threshold: \(String(format: "%.3f", threshold)), StdDev: \(String(format: "%.3f", stdDev))")
        }
        #endif
    }

    // MARK: - Cleanup

    deinit {
        // Synchronous cleanup - engine/tap must be removed on deinit
        inputNode?.removeTap(onBus: 0)
        audioEngine?.stop()
    }
}

// MARK: - Errors

enum AudioError: LocalizedError {
    case invalidFormat
    case microphoneUnavailable

    var errorDescription: String? {
        switch self {
        case .invalidFormat:
            return "Audio format is invalid"
        case .microphoneUnavailable:
            return "Microphone is unavailable"
        }
    }
}
