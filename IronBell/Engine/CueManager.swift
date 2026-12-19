import Foundation
#if canImport(UIKit)
import AVFoundation
import AudioToolbox
import UIKit
#endif

/// Voice, beep and haptic cues during a workout.
final class CueManager {
    var voiceEnabled = true
    var hapticsEnabled = true
    func countDown(_ seconds: Int) {
        let words = ["One", "Two", "Three", "Four", "Five"]
        guard (1...words.count).contains(seconds) else { return }
        stopVoice()
        say(words[seconds - 1])
    }

    func stopVoice() {
        #if canImport(UIKit)
        synthesizer.stopSpeaking(at: .immediate)
        #endif
    }


    #if canImport(UIKit)
    private let synthesizer = AVSpeechSynthesizer()
    /// Serial queue so pre-iOS 27 activate/deactivate calls stay ordered and off the main thread.
    private let sessionQueue = DispatchQueue(label: "IronBell.CueManager.audioSession", qos: .userInitiated)

    func activate() {
        // Mix with (and briefly duck) the athlete's music instead of stopping it.
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .voicePrompt, options: [.mixWithOthers, .duckOthers])
        // Activate off the main thread so the UI isn't blocked while the system arbitrates audio.
        if #available(iOS 27.0, *) {
            session.activate { _, _ in }
        } else {
            sessionQueue.async {
                try? AVAudioSession.sharedInstance().setActive(true)
            }
        }
    }

    func deactivate() {
        synthesizer.stopSpeaking(at: .immediate)
        if #available(iOS 27.0, *) {
            AVAudioSession.sharedInstance().deactivate(options: .notifyOthersOnDeactivation) { _, _ in }
        } else {
            sessionQueue.async {
                try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
            }
        }
    }

    func say(_ text: String) {
        guard voiceEnabled else { return }
        if synthesizer.isSpeaking { synthesizer.stopSpeaking(at: .word) }
        let utterance = AVSpeechUtterance(string: text)
        utterance.rate = 0.52
        utterance.volume = 1.0
        synthesizer.speak(utterance)
    }

    /// Short countdown tick (3, 2, 1).
    func tick() {
        AudioServicesPlaySystemSound(1057)
        if hapticsEnabled { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    }

    /// Work starts.
    func go() {
        AudioServicesPlaySystemSound(1113)
        if hapticsEnabled { UIImpactFeedbackGenerator(style: .heavy).impactOccurred() }
    }

    /// Rest starts.
    func rest() {
        AudioServicesPlaySystemSound(1114)
        if hapticsEnabled { UIImpactFeedbackGenerator(style: .soft).impactOccurred() }
    }

    func tap() {
        if hapticsEnabled { UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
    }

    func finish() {
        AudioServicesPlaySystemSound(1025)
        if hapticsEnabled { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    }
    #else
    func activate() {}
    func deactivate() {}
    func say(_ text: String) {}
    func tick() {}
    func go() {}
    func rest() {}
    func tap() {}
    func finish() {}
    #endif
}
