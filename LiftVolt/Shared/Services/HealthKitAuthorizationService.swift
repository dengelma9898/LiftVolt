//
//  HealthKitAuthorizationService.swift
//  LiftVolt
//
//  Created by LiftVolt Agent on 2025-09-29.
//

import Foundation
import HealthKit
import CoreLocation
import Observation

@Observable
@MainActor
public final class HealthKitAuthorizationService {
    // MARK: - Singleton
    public static let shared = HealthKitAuthorizationService()
    
    // MARK: - Properties
    private let healthStore = HKHealthStore()
    private let locationManager = CLLocationManager()
    private let logger = PrivacyLogger.shared
    
    public private(set) var authorizationStatus: AuthorizationStatus = .notDetermined
    public private(set) var isLocationAuthorized: Bool = false
    public private(set) var lastAuthorizationError: Error?
    
    // MARK: - Types
    public enum AuthorizationStatus {
        case notDetermined
        case authorizing
        case authorized
        case denied
        case notAvailable
    }
    
    public enum AuthorizationError: LocalizedError {
        case healthKitNotAvailable
        case authorizationDenied(type: String)
        case locationPermissionDenied
        case unknownError(Error)
        
        public var errorDescription: String? {
            switch self {
            case .healthKitNotAvailable:
                return "HealthKit ist auf diesem Gerät nicht verfügbar"
            case .authorizationDenied(let type):
                return "Berechtigung für \(type) wurde verweigert"
            case .locationPermissionDenied:
                return "Standortberechtigung wurde verweigert"
            case .unknownError(let error):
                return "Unbekannter Fehler: \(error.localizedDescription)"
            }
        }
    }
    
    // MARK: - Initialization
    private init() {
        checkInitialAuthorizationStatus()
    }
    
    // MARK: - Public Methods
    
    /// Prüft, ob alle erforderlichen Berechtigungen vorhanden sind
    public func checkAuthorizationStatus() async -> Bool {
        guard HKHealthStore.isHealthDataAvailable() else {
            await updateAuthorizationStatus(.notAvailable)
            return false
        }
        
        let requiredTypes = getRequiredHealthKitTypes()
        
        for type in requiredTypes.read {
            let status = healthStore.authorizationStatus(for: type)
            if status != .sharingAuthorized {
                await updateAuthorizationStatus(.denied)
                return false
            }
        }
        
        for type in requiredTypes.share {
            let status = healthStore.authorizationStatus(for: type)
            if status != .sharingAuthorized {
                await updateAuthorizationStatus(.denied)
                return false
            }
        }
        
        await updateAuthorizationStatus(.authorized)
        return true
    }
    
    /// Fordert alle erforderlichen HealthKit-Berechtigungen an
    public func requestAuthorization() async throws {
        guard HKHealthStore.isHealthDataAvailable() else {
            throw AuthorizationError.healthKitNotAvailable
        }
        
        await updateAuthorizationStatus(.authorizing)
        
        do {
            let requiredTypes = getRequiredHealthKitTypes()
            
            try await healthStore.requestAuthorization(
                toShare: Set(requiredTypes.share),
                read: Set(requiredTypes.read)
            )
            
            // Validierung nach der Anfrage
            let isAuthorized = await checkAuthorizationStatus()
            if !isAuthorized {
                let failedTypes = await getFailedAuthorizationTypes()
                
                // Log authorization failure (privacy-safe)
                logger.logHealthKitAuthorization(granted: false, types: failedTypes)
                
                throw AuthorizationError.authorizationDenied(type: failedTypes.joined(separator: ", "))
            } else {
                // Log successful authorization (privacy-safe)
                let grantedTypes = getRequiredHealthKitTypes()
                let typeNames = (grantedTypes.read + grantedTypes.share).map { $0.localizedDescription }
                logger.logHealthKitAuthorization(granted: true, types: typeNames)
            }
            
        } catch {
            await updateAuthorizationStatus(.denied)
            self.lastAuthorizationError = error
            throw AuthorizationError.unknownError(error)
        }
    }
    
    /// Fordert Standortberechtigung für GPS-Tracking an
    public func requestLocationPermission() async throws {
        let currentStatus = locationManager.authorizationStatus
        
        switch currentStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            await updateLocationStatus(true)
            return
        case .denied, .restricted:
            throw AuthorizationError.locationPermissionDenied
        case .notDetermined:
            // Berechtigung anfordern
            await withCheckedContinuation { continuation in
                locationManager.requestWhenInUseAuthorization()
                
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                    let status = self.locationManager.authorizationStatus
                    let authorized = status == .authorizedWhenInUse || status == .authorizedAlways
                    Task { @MainActor in
                        await self.updateLocationStatus(authorized)
                    }
                    continuation.resume()
                }
            }
            
            if !isLocationAuthorized {
                throw AuthorizationError.locationPermissionDenied
            }
        @unknown default:
            throw AuthorizationError.locationPermissionDenied
        }
    }
    
    /// Vollständige Autorisierung für Workout-Features
    public func requestFullAuthorization() async throws {
        try await requestAuthorization()
        try await requestLocationPermission()
    }
    
    /// Gibt detaillierte Informationen über fehlende Berechtigungen zurück
    public func getMissingPermissions() async -> [String] {
        var missing: [String] = []
        
        guard HKHealthStore.isHealthDataAvailable() else {
            missing.append("HealthKit nicht verfügbar")
            return missing
        }
        
        let requiredTypes = getRequiredHealthKitTypes()
        
        for type in requiredTypes.read {
            let status = healthStore.authorizationStatus(for: type)
            if status != .sharingAuthorized {
                missing.append("Lesen: \(type.localizedDescription)")
            }
        }
        
        for type in requiredTypes.share {
            let status = healthStore.authorizationStatus(for: type)
            if status != .sharingAuthorized {
                missing.append("Teilen: \(type.localizedDescription)")
            }
        }
        
        if !isLocationAuthorized {
            missing.append("Standortberechtigung")
        }
        
        return missing
    }
    
    // MARK: - Private Methods
    
    private func checkInitialAuthorizationStatus() {
        Task {
            await checkAuthorizationStatus()
            await updateLocationStatus(isLocationPermissionGranted())
        }
    }
    
    private func getRequiredHealthKitTypes() -> (read: [HKObjectType], share: [HKSampleType]) {
        let readTypes: [HKObjectType] = [
            HKObjectType.quantityType(forIdentifier: .heartRate)!,
            HKObjectType.quantityType(forIdentifier: .distanceWalkingRunning)!,
            HKObjectType.quantityType(forIdentifier: .activeEnergyBurned)!,
            HKSeriesType.workoutRoute(),
            // Wichtig: Lesen von Workout-Routen erfordert zusätzliches Lesen von Workout-Typen
            HKObjectType.workoutType()
        ]
        
        let shareTypes: [HKSampleType] = [
            HKObjectType.workoutType(),
            HKObjectType.quantityType(forIdentifier: .heartRate)!,
            HKObjectType.quantityType(forIdentifier: .distanceWalkingRunning)!,
            HKObjectType.quantityType(forIdentifier: .activeEnergyBurned)!,
            HKSeriesType.workoutRoute()
        ]
        
        return (read: readTypes, share: shareTypes)
    }
    
    private func getFailedAuthorizationTypes() async -> [String] {
        let requiredTypes = getRequiredHealthKitTypes()
        var failed: [String] = []
        
        for type in requiredTypes.read {
            let status = healthStore.authorizationStatus(for: type)
            if status != .sharingAuthorized {
                failed.append(type.localizedDescription)
            }
        }
        
        for type in requiredTypes.share {
            let status = healthStore.authorizationStatus(for: type)
            if status != .sharingAuthorized {
                failed.append(type.localizedDescription)
            }
        }
        
        return failed
    }
    
    private func isLocationPermissionGranted() -> Bool {
        let status = locationManager.authorizationStatus
        return status == .authorizedWhenInUse || status == .authorizedAlways
    }
    
    @MainActor
    private func updateAuthorizationStatus(_ status: AuthorizationStatus) {
        self.authorizationStatus = status
    }
    
    @MainActor
    private func updateLocationStatus(_ authorized: Bool) {
        self.isLocationAuthorized = authorized
    }
}

// MARK: - HKObjectType Extensions
extension HKObjectType {
    var localizedDescription: String {
        switch self {
        case HKObjectType.quantityType(forIdentifier: .heartRate):
            return "Herzfrequenz"
        case HKObjectType.quantityType(forIdentifier: .distanceWalkingRunning):
            return "Laufstrecke"
        case HKObjectType.quantityType(forIdentifier: .activeEnergyBurned):
            return "Verbrannte Kalorien"
        case HKSeriesType.workoutRoute():
            return "GPS-Route"
        case HKObjectType.workoutType():
            return "Workouts"
        default:
            return "Unbekannter Typ"
        }
    }
}