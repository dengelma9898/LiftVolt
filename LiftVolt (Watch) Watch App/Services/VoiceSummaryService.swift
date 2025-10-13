//
//  VoiceSummaryService.swift
//  LiftVolt (Watch) Watch App
//
//  Created by LiftVolt Agent on 2025-10-06.
//

import Foundation
import AVFoundation
import Observation
import WatchKit

@MainActor
@Observable
final class VoiceSummaryService: NSObject {
    static let shared = VoiceSummaryService()
    
    private let synthesizer = AVSpeechSynthesizer()
    private let preferencesService = PreferencesService.shared
    
    private override init() {
        super.init()
        // Konfiguriere Audio-Session für Watch
        do {
            let audioSession = AVAudioSession.sharedInstance()
            
            // Konfiguriere Audio-Session für Sprachausgabe
            try audioSession.setCategory(.playback, mode: .spokenAudio, options: [.mixWithOthers, .duckOthers])
            
            // Aktiviere Audio-Session
            try audioSession.setActive(true)
            
        } catch {
            print("[VoiceSummary] Audio session setup error: \(error)")
        }
        
        // Setze Delegate für Synthesizer
        synthesizer.delegate = self
    }
    
    // MARK: - Public API
    
    /// Spricht eine Kilometer-Zusammenfassung mit Haptik-Fallback (optimiert für < 300ms Latenz)
    func speakKilometerSummary(
        segmentIndex: Int,
        avgPace: Double,
        avgHeartRate: Double,
        duration: TimeInterval
    ) {
        // Prüfe ob Voice Summary aktiviert ist
        guard preferencesService.voiceSummaryEnabled else {
            playHapticFallback()
            return
        }
        
        // Performance: Prüfe ob Gerät lautlos ist (parallel)
        let deviceSilent = isDeviceSilent()
        if deviceSilent {
            playHapticFallback()
            return
        }
        
        // Audio-Session aktivieren vor dem Sprechen
        do {
            let audioSession = AVAudioSession.sharedInstance()
            
            // Aktiviere Audio-Session
            try audioSession.setActive(true)
        } catch {
            print("[VoiceSummary] Failed to activate audio session: \(error)")
            playHapticFallback()
            return
        }
        
        // Performance: Unterbreche laufende Ansagen sofort
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        
        // Performance: Text-Generierung parallel
        let text = generateVoiceText(
            segmentIndex: segmentIndex,
            avgPace: avgPace,
            avgHeartRate: avgHeartRate,
            duration: duration
        )
        
        let utterance = AVSpeechUtterance(string: text)
        
        // Performance: Sprache und Rate vorberechnen
        utterance.voice = AVSpeechSynthesisVoice(language: "de-DE") // Explizit Deutsch
        utterance.rate = 0.5 // Normale Geschwindigkeit
        utterance.volume = 1.0
        
        // Performance: Direkte synchrone Sprachausgabe
        print("[VoiceSummary] About to speak: \(text)")
        self.synthesizer.speak(utterance)
        print("[VoiceSummary] Speaking: \(text)")
        
        // Performance: Haptik-Feedback sofort (statt nach 0.5s)
        if self.preferencesService.hapticsEnabled {
            WKInterfaceDevice.current().play(.click)
        }
    }
    
    /// Stoppt alle laufenden Ansagen
    func stopSpeaking() {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
            print("[VoiceSummary] Stopped speaking")
        }
    }
    
    /// Prüft ob gerade gesprochen wird
    var isSpeaking: Bool {
        return synthesizer.isSpeaking
    }
    
    /// Testet die Sprachausgabe mit Dummy-Text
    func testVoiceOutput() {
        // Prüfe ob Voice Summary aktiviert ist
        guard preferencesService.voiceSummaryEnabled else {
            playHapticFallback()
            return
        }
        
        // Audio-Session aktivieren vor dem Sprechen
        do {
            let audioSession = AVAudioSession.sharedInstance()
            
            // Aktiviere Audio-Session
            try audioSession.setActive(true)
            
        } catch {
            print("[VoiceSummary] Failed to activate audio session: \(error)")
            playHapticFallback()
            return
        }
        
        // Performance: Unterbreche laufende Ansagen sofort
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        
        let testText = "Test der Sprachausgabe mit normaler Geschwindigkeit."
        
        let utterance = AVSpeechUtterance(string: testText)
        
        // Performance: Sprache und Rate vorberechnen
        if let germanVoice = AVSpeechSynthesisVoice(language: "de-DE") {
            utterance.voice = germanVoice
        } else {
            utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
        }
        utterance.rate = 0.3 // Langsamere Geschwindigkeit für bessere Verständlichkeit
        utterance.volume = 1.0
        utterance.pitchMultiplier = 1.0
        
        // Performance: Direkte synchrone Sprachausgabe
        self.synthesizer.speak(utterance)
        
        // Performance: Haptik-Feedback sofort (statt nach 0.5s)
        if self.preferencesService.hapticsEnabled {
            WKInterfaceDevice.current().play(.click)
        }
    }
    
    // MARK: - Private Methods
    
    private func generateVoiceText(
        segmentIndex: Int,
        avgPace: Double,
        avgHeartRate: Double,
        duration: TimeInterval
    ) -> String {
        let paceFormatted = formatPaceForSpeech(avgPace)
        let durationFormatted = formatDurationForSpeech(duration)
        
        return String(format: NSLocalizedString("voice.km.template", comment: ""),
                     segmentIndex,
                     paceFormatted,
                     Int(avgHeartRate),
                     durationFormatted)
    }
    
    private func formatPaceForSpeech(_ paceInSecondsPerKm: Double) -> String {
        guard paceInSecondsPerKm > 0 else { return "unbekannt" }
        let minutes = Int(paceInSecondsPerKm) / 60
        let seconds = Int(paceInSecondsPerKm) % 60
        return String(format: "%d Minuten %d Sekunden", minutes, seconds)
    }
    
    private func formatDurationForSpeech(_ duration: TimeInterval) -> String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        return String(format: "%d Minuten %d Sekunden", minutes, seconds)
    }
    
    private func isDeviceSilent() -> Bool {
        // Prüfe ob das Gerät lautlos ist
        // Auf watchOS können wir nicht direkt auf den Silent-Modus zugreifen
        // Stattdessen prüfen wir die Audio-Session-Konfiguration
        let audioSession = AVAudioSession.sharedInstance()
        
        // Wenn die Audio-Session nicht aktiv ist oder auf stumm geschaltet wurde
        return !audioSession.isOtherAudioPlaying && audioSession.outputVolume == 0.0
    }
    
    private func playHapticFallback() {
        guard preferencesService.hapticsEnabled else { return }
        
        // Spielt eine Sequenz von Haptik-Feedback ab
        WKInterfaceDevice.current().play(.notification)
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            WKInterfaceDevice.current().play(.click)
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            WKInterfaceDevice.current().play(.click)
        }
        
        // Haptic fallback sequence completed
    }
}

// MARK: - AVSpeechSynthesizerDelegate
@MainActor
extension VoiceSummaryService: @preconcurrency AVSpeechSynthesizerDelegate {
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
        // Speech started
    }
    
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        // Speech finished
    }
    
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        // Speech cancelled
    }
    
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didPause utterance: AVSpeechUtterance) {
        // Speech paused
    }
    
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didContinue utterance: AVSpeechUtterance) {
        // Speech continued
    }
    
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, willSpeakRangeOfSpeechString characterRange: NSRange, utterance: AVSpeechUtterance) {
        // Will speak range
    }
}
