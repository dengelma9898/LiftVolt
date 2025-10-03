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
public final class HealthKitAuthorizationService: NSObject {
    // MARK: - Singleton
    public static let shared = HealthKitAuthorizationService()
    
    // MARK: - Properties
    private let healthStore = HKHealthStore()
    private let locationManager = CLLocationManager()
    private let logger = PrivacyLogger.shared
    
    public private(set) var authorizationStatus: AuthorizationStatus = .notDetermined
    public private(set) var isLocationAuthorized: Bool = false
    public private(set) var lastAuthorizationError: Error?
    private var pendingLocationContinuation: CheckedContinuation<Bool, Never>?
    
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
    private override init() {
        super.init()
        locationManager.delegate = self
        checkInitialAuthorizationStatus()
    }
    
    // MARK: - Public Methods
    
    /// Prüft, ob alle erforderlichen Berechtigungen vorhanden sind
    public func checkAuthorizationStatus() async -> Bool {
        guard HKHealthStore.isHealthDataAvailable() else {
        updateAuthorizationStatus(.notAvailable)
            return false
        }
        
        let requiredTypes = getRequiredHealthKitTypes()
        
        for type in requiredTypes.read {
            let status = healthStore.authorizationStatus(for: type)
            if status != .sharingAuthorized {
                updateAuthorizationStatus(.denied)
                return false
            }
        }
        
        for type in requiredTypes.share {
            let status = healthStore.authorizationStatus(for: type)
            if status != .sharingAuthorized {
                updateAuthorizationStatus(.denied)
                return false
            }
        }
        
        updateAuthorizationStatus(.authorized)
        return true
    }
    
    /// Fordert alle erforderlichen HealthKit-Berechtigungen an
    public func requestAuthorization() async throws {
        guard HKHealthStore.isHealthDataAvailable() else {
            throw AuthorizationError.healthKitNotAvailable
        }
        
        updateAuthorizationStatus(.authorizing)
        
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
            updateAuthorizationStatus(.denied)
            self.lastAuthorizationError = error
            throw AuthorizationError.unknownError(error)
        }
    }
    
    /// Fordert Standortberechtigung für GPS-Tracking an
    public func requestLocationPermission() async throws {
        let currentStatus = locationManager.authorizationStatus
        switch currentStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            updateLocationStatus(true)
            return
        case .denied, .restricted:
            throw AuthorizationError.locationPermissionDenied
        case .notDetermined:
            let authorized = await withCheckedContinuation { (continuation: CheckedContinuation<Bool, Never>) in
                self.pendingLocationContinuation = continuation
                self.locationManager.requestWhenInUseAuthorization()
            }
            updateLocationStatus(authorized)
            if !authorized { throw AuthorizationError.locationPermissionDenied }
        @unknown default:
            throw AuthorizationError.locationPermissionDenied
        }
    }
    
    /// Vollständige Autorisierung für Workout-Features
    public func requestFullAuthorization() async throws {
        try await requestAuthorization()
        try await requestLocationPermission()
    }

    // MARK: - Background Location Management
    public func setBackgroundLocationUpdatesEnabled(_ enabled: Bool) {
        // Nur setzen, wenn WhenInUse/Always erteilt wurde
        let status = locationManager.authorizationStatus
        let authorized = status == .authorizedWhenInUse || status == .authorizedAlways
        guard authorized else { return }
        locationManager.allowsBackgroundLocationUpdates = enabled
        locationManager.pausesLocationUpdatesAutomatically = true
        if enabled {
            locationManager.startUpdatingLocation()
        } else {
            locationManager.stopUpdatingLocation()
        }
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
            _ = await checkAuthorizationStatus()
            updateLocationStatus(isLocationPermissionGranted())
        }
    }
    
    private func getRequiredHealthKitTypes() -> (read: [HKObjectType], share: [HKSampleType]) {
        let readTypes: [HKObjectType] = [
            HKObjectType.quantityType(forIdentifier: .heartRate)!,
            HKObjectType.quantityType(forIdentifier: .distanceWalkingRunning)!,
            HKObjectType.quantityType(forIdentifier: .distanceCycling)!,
            HKObjectType.quantityType(forIdentifier: .activeEnergyBurned)!,
            HKSeriesType.workoutRoute(),
            HKObjectType.workoutType()
        ]
        
        let shareTypes: [HKSampleType] = [
            HKObjectType.workoutType(),
            HKObjectType.quantityType(forIdentifier: .heartRate)!,
            HKObjectType.quantityType(forIdentifier: .distanceWalkingRunning)!,
            HKObjectType.quantityType(forIdentifier: .distanceCycling)!,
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

// MARK: - CLLocationManagerDelegate
extension HealthKitAuthorizationService: CLLocationManagerDelegate {
    public func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        let authorized = status == .authorizedWhenInUse || status == .authorizedAlways
        Task { @MainActor in
            self.updateLocationStatus(authorized)
            if let cont = self.pendingLocationContinuation {
                cont.resume(returning: authorized)
                self.pendingLocationContinuation = nil
            }
        }
    }

    public func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus) {
        // Fallback für iOS < 14
        locationManagerDidChangeAuthorization(manager)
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
        case HKObjectType.quantityType(forIdentifier: .distanceCycling):
            return "Radfahrstrecke"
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