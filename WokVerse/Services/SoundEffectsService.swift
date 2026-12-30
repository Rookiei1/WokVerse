import AVFoundation
import UIKit

/// Lightweight zero-asset procedural sound synthesizer + haptics for tactile 2D game feedback.
final class SoundEffectsService {
    static let shared = SoundEffectsService()

    private let engine = AVAudioEngine()
    private let playerNode = AVAudioPlayerNode()
    private var format: AVAudioFormat?
    private var isStarted = false

    private init() {
        let sampleRate = 44100.0
        guard let fmt = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1) else { return }
        format = fmt
        engine.attach(playerNode)
        engine.connect(playerNode, to: engine.mainMixerNode, format: fmt)
    }

    private func ensureEngineRunning() {
        guard !isStarted else { return }
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
            try engine.start()
            playerNode.play()
            isStarted = true
        } catch {
            // Gracefully skip audio on headless test/simulator environments
        }
    }

    func playTap(enabled: Bool) {
        triggerHaptic(.light)
        guard enabled else { return }
        playTone(frequencies: [520], duration: 0.045, gain: 0.12)
    }

    func playCoin(enabled: Bool) {
        triggerHaptic(.medium)
        guard enabled else { return }
        playTone(frequencies: [880, 1174], duration: 0.08, gain: 0.16)
    }

    func playSuccess(enabled: Bool) {
        triggerHaptic(.light)
        guard enabled else { return }
        playTone(frequencies: [587, 784], duration: 0.085, gain: 0.15)
    }

    func playLevelUp(enabled: Bool) {
        triggerNotificationHaptic(.success)
        guard enabled else { return }
        playTone(frequencies: [523, 659, 784, 1046], duration: 0.085, gain: 0.16)
    }

    func playSizzle(enabled: Bool) {
        triggerHaptic(.rigid)
        guard enabled else { return }
        playNoiseBurst(duration: 0.09, gain: 0.14)
    }

    private func playTone(frequencies: [Double], duration: Double, gain: Float) {
        guard let format else { return }
        ensureEngineRunning()
        guard isStarted else { return }

        let sr = format.sampleRate
        let noteFrames = Int(sr * duration)
        let totalFrames = noteFrames * frequencies.count
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(totalFrames)) else { return }
        buffer.frameLength = AVAudioFrameCount(totalFrames)
        guard let channel = buffer.floatChannelData?[0] else { return }

        for (index, freq) in frequencies.enumerated() {
            let offset = index * noteFrames
            for i in 0..<noteFrames {
                let t = Double(i) / sr
                let env = Float(1.0 - (Double(i) / Double(noteFrames)))
                let sample = Float(sin(2.0 * .pi * freq * t)) * gain * env
                channel[offset + i] = sample
            }
        }
        playerNode.scheduleBuffer(buffer, completionHandler: nil)
    }

    private func playNoiseBurst(duration: Double, gain: Float) {
        guard let format else { return }
        ensureEngineRunning()
        guard isStarted else { return }

        let totalFrames = Int(format.sampleRate * duration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(totalFrames)) else { return }
        buffer.frameLength = AVAudioFrameCount(totalFrames)
        guard let channel = buffer.floatChannelData?[0] else { return }

        for i in 0..<totalFrames {
            let env = Float(1.0 - (Double(i) / Double(totalFrames)))
            channel[i] = Float.random(in: -1...1) * gain * env
        }
        playerNode.scheduleBuffer(buffer, completionHandler: nil)
    }

    private func triggerHaptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        DispatchQueue.main.async {
            let gen = UIImpactFeedbackGenerator(style: style)
            gen.impactOccurred()
        }
    }

    private func triggerNotificationHaptic(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        DispatchQueue.main.async {
            let gen = UINotificationFeedbackGenerator()
            gen.notificationOccurred(type)
        }
    }
}
