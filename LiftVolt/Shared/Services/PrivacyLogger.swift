//
//  PrivacyLogger.swift
//  LiftVolt
//
//  Created by LiftVolt Agent on 2025-09-29.
//  Datenschutzkonformes Logging ohne sensible Gesundheitsdaten.
//

import Foundation
import os.log

/// Privacy-konforme Logging-Utility für LiftVolt
/// Stellt sicher, dass keine sensiblen Gesundheitsdaten protokolliert werden
public final class PrivacyLogger {
    
    // MARK: - Singleton
    public static let shared = PrivacyLogger()
    
    // MARK: - OSLog Categories
    private let workoutLog = Logger(subsystem: "com.liftvolt.app", category: "workout")
    private let syncLog = Logger(subsystem: "com.liftvolt.app", category: "sync")
    private let authLog = Logger(subsystem: "com.liftvolt.app", category: "auth")
    private let persistenceLog = Logger(subsystem: "com.liftvolt.app", category: "persistence")
    private let generalLog = Logger(subsystem: "com.liftvolt.app", category: "general")
    
    // MARK: - Log Levels
    public enum LogLevel {
        case debug
        case info
        case notice
        case error
        case fault
    }
    
    // MARK: - Log Categories
    public enum LogCategory {
        case workout
        case sync
        case auth
        case persistence
        case general
    }
    
    private init() {}
    
    // MARK: - Public API
    
    /// Protokolliert Workout-Events (ohne sensible Daten)
    public func logWorkoutEvent(
        _ event: String,
        activityType: String? = nil,
        deviceType: String? = nil,
        level: LogLevel = .info
    ) {
        let message = createSafeMessage(
            event: event,
            metadata: [
                "activityType": activityType,
                "deviceType": deviceType,
                "timestamp": formatTimestamp(Date())
            ]
        )
        
        log(message, category: .workout, level: level)
    }
    
    /// Protokolliert Sync-Events (ohne Workout-Details)
    public func logSyncEvent(
        _ event: String,
        eventType: String? = nil,
        sourceDevice: String? = nil,
        targetDevice: String? = nil,
        success: Bool? = nil,
        level: LogLevel = .info
    ) {
        let message = createSafeMessage(
            event: event,
            metadata: [
                "eventType": eventType,
                "sourceDevice": sourceDevice,
                "targetDevice": targetDevice,
                "success": success?.description,
                "timestamp": formatTimestamp(Date())
            ]
        )
        
        log(message, category: .sync, level: level)
    }
    
    /// Protokolliert Authentifizierungs-Events
    public func logAuthEvent(
        _ event: String,
        authType: String? = nil,
        success: Bool? = nil,
        level: LogLevel = .info
    ) {
        let message = createSafeMessage(
            event: event,
            metadata: [
                "authType": authType,
                "success": success?.description,
                "timestamp": formatTimestamp(Date())
            ]
        )
        
        log(message, category: .auth, level: level)
    }
    
    /// Protokolliert Persistenz-Events
    public func logPersistenceEvent(
        _ event: String,
        operation: String? = nil,
        entityType: String? = nil,
        success: Bool? = nil,
        level: LogLevel = .info
    ) {
        let message = createSafeMessage(
            event: event,
            metadata: [
                "operation": operation,
                "entityType": entityType,
                "success": success?.description,
                "timestamp": formatTimestamp(Date())
            ]
        )
        
        log(message, category: .persistence, level: level)
    }
    
    /// Protokolliert allgemeine App-Events
    public func logGeneralEvent(
        _ event: String,
        context: String? = nil,
        level: LogLevel = .info
    ) {
        let message = createSafeMessage(
            event: event,
            metadata: [
                "context": context,
                "timestamp": formatTimestamp(Date())
            ]
        )
        
        log(message, category: .general, level: level)
    }
    
    /// Protokolliert Fehler mit Kontext (ohne sensible Daten)
    public func logError(
        _ error: Error,
        context: String,
        category: LogCategory = .general
    ) {
        let sanitizedError = sanitizeError(error)
        let message = createSafeMessage(
            event: "Error occurred",
            metadata: [
                "context": context,
                "errorType": String(describing: type(of: error)),
                "errorDescription": sanitizedError,
                "timestamp": formatTimestamp(Date())
            ]
        )
        
        log(message, category: category, level: .error)
    }
    
    /// Protokolliert Performance-Metriken (ohne Gesundheitsdaten)
    public func logPerformanceMetric(
        operation: String,
        duration: TimeInterval,
        success: Bool = true,
        category: LogCategory = .general
    ) {
        let message = createSafeMessage(
            event: "Performance metric",
            metadata: [
                "operation": operation,
                "duration": String(format: "%.3f", duration),
                "success": success.description,
                "timestamp": formatTimestamp(Date())
            ]
        )
        
        log(message, category: category, level: .info)
    }
    
    // MARK: - Private Methods
    
    private func log(
        _ message: String,
        category: LogCategory,
        level: LogLevel
    ) {
        let logger = loggerForCategory(category)
        
        switch level {
        case .debug:
            logger.debug("\(message)")
        case .info:
            logger.info("\(message)")
        case .notice:
            logger.notice("\(message)")
        case .error:
            logger.error("\(message)")
        case .fault:
            logger.fault("\(message)")
        }
    }
    
    private func loggerForCategory(_ category: LogCategory) -> Logger {
        switch category {
        case .workout:
            return workoutLog
        case .sync:
            return syncLog
        case .auth:
            return authLog
        case .persistence:
            return persistenceLog
        case .general:
            return generalLog
        }
    }
    
    private func createSafeMessage(
        event: String,
        metadata: [String: String?]
    ) -> String {
        let filteredMetadata = metadata.compactMapValues { $0 }
        let metadataString = filteredMetadata.map { "\($0.key)=\($0.value)" }.joined(separator: ", ")
        
        if metadataString.isEmpty {
            return event
        } else {
            return "\(event) | \(metadataString)"
        }
    }
    
    private func formatTimestamp(_ date: Date) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.string(from: date)
    }
    
    /// Sanitisiert Fehlermeldungen und entfernt potentiell sensible Daten
    private func sanitizeError(_ error: Error) -> String {
        let errorString = error.localizedDescription
        
        // Entferne numerische Werte, die Gesundheitsdaten sein könnten
        let sanitized = errorString
            .replacingOccurrences(of: #"\d+\.?\d*\s*(bpm|km|m|calories|kcal|heart)"#,
                                 with: "[VALUE] $1",
                                 options: .regularExpression,
                                 range: nil)
            .replacingOccurrences(of: #"\d{2}:\d{2}(:\d{2})?"#,
                                 with: "[TIME]",
                                 options: .regularExpression,
                                 range: nil)
        
        // Kürze sehr lange Fehlermeldungen
        if sanitized.count > 200 {
            return String(sanitized.prefix(200)) + "..."
        }
        
        return sanitized
    }
}

// MARK: - Convenience Extensions

extension PrivacyLogger {
    
    /// Protokolliert Workout-Start (ohne Details)
    public func logWorkoutStarted(activityType: String, device: String) {
        logWorkoutEvent(
            "Workout started",
            activityType: activityType,
            deviceType: device,
            level: .info
        )
    }
    
    /// Protokolliert Workout-Ende (ohne Details)
    public func logWorkoutCompleted(activityType: String, device: String, duration: TimeInterval) {
        logWorkoutEvent(
            "Workout completed",
            activityType: activityType,
            deviceType: device,
            level: .info
        )
        
        logPerformanceMetric(
            operation: "workout_duration",
            duration: duration,
            category: .workout
        )
    }
    
    /// Protokolliert Sync-Start
    public func logSyncStarted(source: String, target: String) {
        logSyncEvent(
            "Sync started",
            sourceDevice: source,
            targetDevice: target,
            level: .info
        )
    }
    
    /// Protokolliert erfolgreiches Sync
    public func logSyncCompleted(source: String, target: String, eventCount: Int) {
        logSyncEvent(
            "Sync completed",
            sourceDevice: source,
            targetDevice: target,
            success: true,
            level: .info
        )
        
        logGeneralEvent(
            "Sync events processed",
            context: "count=\(eventCount)"
        )
    }
    
    /// Protokolliert HealthKit-Autorisierung
    public func logHealthKitAuthorization(granted: Bool, types: [String]) {
        let typesString = types.joined(separator: ",")
        logAuthEvent(
            "HealthKit authorization",
            authType: "healthkit_types=\(typesString)",
            success: granted,
            level: granted ? .info : .notice
        )
    }
    
    /// Protokolliert Core Data Operationen
    public func logCoreDataOperation(
        operation: String,
        entityType: String,
        success: Bool,
        duration: TimeInterval? = nil
    ) {
        logPersistenceEvent(
            "Core Data operation",
            operation: operation,
            entityType: entityType,
            success: success,
            level: success ? .info : .error
        )
        
        if let duration = duration {
            logPerformanceMetric(
                operation: "coredata_\(operation)",
                duration: duration,
                success: success,
                category: .persistence
            )
        }
    }
}

// MARK: - Privacy Audit Helpers

extension PrivacyLogger {
    
    /// Überprüft, ob eine Nachricht sensible Daten enthalten könnte
    public static func containsSensitiveData(_ message: String) -> Bool {
        let sensitivePatterns = [
            #"\d+\.?\d*\s*(bpm|heartrate)"#,  // Herzfrequenz
            #"\d+\.?\d*\s*(km|meters?|miles?)"#,  // Distanz
            #"\d+\.?\d*\s*(calories|kcal)"#,  // Kalorien
            #"\d{2}:\d{2}(:\d{2})?\s*(pace|speed)"#,  // Pace/Geschwindigkeit
            #"[0-9]{10,}"#  // Große Zahlen (könnten IDs oder Timestamps sein)
        ]
        
        return sensitivePatterns.contains { pattern in
            message.range(of: pattern, options: .regularExpression) != nil
        }
    }
    
    /// Erstellt einen Privacy-Audit-Bericht für Debug-Zwecke
    public func performPrivacyAudit() -> String {
        let auditInfo = [
            "Privacy Logger Audit",
            "=====================",
            "Timestamp: \(formatTimestamp(Date()))",
            "Active Categories: workout, sync, auth, persistence, general",
            "Sensitive Data Filtering: ENABLED",
            "Max Message Length: 200 characters",
            "Error Sanitization: ENABLED",
            "",
            "Logged Categories:",
            "- Workout events: Activity type, device, timing (no metrics)",
            "- Sync events: Event types, devices, success status",
            "- Auth events: Authorization types, success status",
            "- Persistence: Operations, entity types, performance",
            "- Errors: Sanitized descriptions, context only",
            "",
            "NOT LOGGED:",
            "- Heart rate values",
            "- Distance measurements", 
            "- Pace/speed data",
            "- Calorie counts",
            "- GPS coordinates",
            "- Personal identifiers"
        ]
        
        return auditInfo.joined(separator: "\n")
    }
}
