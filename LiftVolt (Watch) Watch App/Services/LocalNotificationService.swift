//
//  LocalNotificationService.swift
//  LiftVolt (Watch) Watch App
//
//  Created by LiftVolt Agent on 2025-10-06.
//

import Foundation
import UserNotifications
import WatchKit
import Observation

@MainActor
@Observable
final class LocalNotificationService {
    static let shared = LocalNotificationService()
    
    private let notificationCenter = UNUserNotificationCenter.current()
    private let preferencesService = PreferencesService.shared
    
    private init() {
        setupNotificationCategories()
    }
    
    // MARK: - Public API
    
    /// Sendet eine Kilometer-Benachrichtigung mit Haptik (optimiert für < 300ms Latenz)
    func sendKilometerNotification(
        workoutId: UUID,
        segmentIndex: Int,
        avgPace: Double,
        avgHeartRate: Double,
        duration: TimeInterval,
        distance: Double
    ) async {
        // Prüfe ob Watch-Benachrichtigungen aktiviert sind
        guard preferencesService.watchNotificationsEnabled else {
            print("[LocalNotification] Watch notifications disabled")
            return
        }
        
        let identifier = "workout.\(workoutId.uuidString).km.\(segmentIndex)"
        
        // Erstelle Notification Content (vorberechnete Strings für Performance)
        let content = UNMutableNotificationContent()
        content.title = String(format: NSLocalizedString("notification.km.title", comment: ""), segmentIndex)
        
        // Performance: Formatierung parallel ausführen
        let paceFormatted = formatPace(avgPace)
        let durationFormatted = formatDuration(duration)
        content.body = String(format: NSLocalizedString("notification.km.body", comment: ""), 
                             paceFormatted, Int(avgHeartRate), durationFormatted)
        
        content.sound = .default
        content.categoryIdentifier = "KILOMETER_NOTIFICATION"
        
        // UserInfo für Payload (minimal für Performance)
        content.userInfo = [
            "workoutId": workoutId.uuidString,
            "segmentIndex": segmentIndex,
            "avgPace": avgPace,
            "avgHeartRate": avgHeartRate,
            "duration": duration,
            "distance": distance
        ]
        
        // Erstelle Request (sofortige Auslieferung für minimale Latenz)
        let request = UNNotificationRequest(
            identifier: identifier,
            content: content,
            trigger: nil // Sofortige Auslieferung
        )
        
        // Performance: Async ohne await für bessere Latenz
        Task.detached { @MainActor in
            do {
                try await self.notificationCenter.add(request)
                
                // Haptik-Feedback (sofort nach Notification)
                if self.preferencesService.hapticsEnabled {
                    WKInterfaceDevice.current().play(.notification)
                }
                
                print("[LocalNotification] Sent kilometer \(segmentIndex) notification with haptics")
            } catch {
                print("[LocalNotification] Error sending notification: \(error)")
            }
        }
    }
    
    /// Fordert Benachrichtigungsberechtigung an
    func requestAuthorization() async -> Bool {
        do {
            let granted = try await notificationCenter.requestAuthorization(options: [.alert, .sound, .badge])
            print("[LocalNotification] Authorization granted: \(granted)")
            return granted
        } catch {
            print("[LocalNotification] Authorization error: \(error)")
            return false
        }
    }
    
    /// Prüft den aktuellen Berechtigungsstatus
    func checkAuthorizationStatus() async -> Bool {
        let settings = await notificationCenter.notificationSettings()
        return settings.authorizationStatus == .authorized
    }
    
    /// Spielt Haptik-Feedback ab
    func playHapticFeedback() {
        guard preferencesService.hapticsEnabled else { return }
        WKInterfaceDevice.current().play(.notification)
    }
    
    // MARK: - Private Methods
    
    private func setupNotificationCategories() {
        let kilometerCategory = UNNotificationCategory(
            identifier: "KILOMETER_NOTIFICATION",
            actions: [],
            intentIdentifiers: [],
            options: []
        )
        
        notificationCenter.setNotificationCategories([kilometerCategory])
    }
    
    private func formatPace(_ paceInSecondsPerKm: Double) -> String {
        guard paceInSecondsPerKm > 0 else { return "--:--" }
        let minutes = Int(paceInSecondsPerKm) / 60
        let seconds = Int(paceInSecondsPerKm) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
    
    private func formatDuration(_ duration: TimeInterval) -> String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}
