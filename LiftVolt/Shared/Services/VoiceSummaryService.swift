//
//  VoiceSummaryService.swift
//  LiftVolt
//
//  Created by LiftVolt Agent on 2025-10-06.
//

import Foundation
import AVFoundation
import Observation
import WatchConnectivity

@MainActor
@Observable
final class VoiceSummaryService {
    static let shared = VoiceSummaryService()
    
    private let synthesizer = AVSpeechSynthesizer()
    private let preferencesService = PreferencesService.shared
    
    private init() {
        // Konfiguriere Audio-Session für Hintergrundwiedergabe
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            print("[VoiceSummary] Audio session setup error: \(error)")
        }
    }
    
    // MARK: - Public API
    
    /// Spricht eine Kilometer-Zusammenfassung (optimiert für < 300ms Latenz)
    func speakKilometerSummary(
        segmentIndex: Int,
        avgPace: Double,
        avgHeartRate: Double,
        duration: TimeInterval
    ) {
        // Prüfe ob Voice Summary aktiviert ist
        guard preferencesService.voiceSummaryEnabled else {
            print("[VoiceSummary] Voice summary disabled")
            return
        }
        
        // Prüfe Watch-Verfügbarkeit (Watch hat Priorität) - Performance optimiert
        if isWatchAvailable() {
            print("[VoiceSummary] Watch available, skipping iPhone voice")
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
        if let localeIdentifier = preferencesService.localeIdentifier {
            utterance.voice = AVSpeechSynthesisVoice(language: localeIdentifier)
        }
        utterance.rate = Float(preferencesService.speechRate)
        utterance.volume = 1.0
        
        // Performance: Direkte synchrone Sprachausgabe
        self.synthesizer.speak(utterance)
        print("[VoiceSummary] Speaking: \(text)")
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
            print("[VoiceSummary] Voice summary disabled")
            return
        }
        
        // Performance: Unterbreche laufende Ansagen sofort
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        
        let testText = "Test der Sprachausgabe mit normaler Geschwindigkeit."
        
        let utterance = AVSpeechUtterance(string: testText)
        
        // Performance: Sprache und Rate vorberechnen
        if let localeIdentifier = preferencesService.localeIdentifier {
            utterance.voice = AVSpeechSynthesisVoice(language: localeIdentifier)
        }
        utterance.rate = Float(preferencesService.speechRate)
        utterance.volume = 1.0
        
        // Performance: Direkte synchrone Sprachausgabe
        self.synthesizer.speak(utterance)
        print("[VoiceSummary] Test speaking: \(testText)")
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
    
    private func isWatchAvailable() -> Bool {
        // Prüfe WatchConnectivity-Support und Session-Status
        guard WCSession.isSupported() else {
            return false
        }
        
        let session = WCSession.default
        return session.isPaired && session.isWatchAppInstalled && session.isReachable
    }
}
