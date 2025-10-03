//
//  HealthKitAuthorizationService.swift
//  LiftVolt (Watch) Watch App
//
//  Created by LiftVolt Agent on 2025-09-29.
//

import Foundation
import HealthKit
import Observation

/// watchOS-specific HealthKit authorization service
@Observable
@MainActor
public final class HealthKitAuthorizationService {
    public static let shared = HealthKitAuthorizationService()
    
    public enum AuthorizationStatus {
        case notDetermined
        case denied
        case authorized
    }
    
    public enum AuthorizationError: Error, LocalizedError {
        case healthKitNotAvailable
        case authorizationDenied(type: String)
        case unknown(Error)
        
        public var errorDescription: String? {
            switch self {
            case .healthKitNotAvailable:
                return "HealthKit ist auf diesem Gerät nicht verfügbar"
            case .authorizationDenied(let type):
                return "Berechtigung für \(type) verweigert"
            case .unknown(let error):
                return "Unbekannter Fehler: \(error.localizedDescription)"
            }
        }
    }
    
    // MARK: - Properties
    public private(set) var authorizationStatus: AuthorizationStatus = .notDetermined
    private let healthStore = HKHealthStore()
    
    // MARK: - Initialization
    private init() {
        Task {
            await checkAuthorizationStatus()
        }
    }
    
    // MARK: - Public API
    
    /// Checks current authorization status
    @discardableResult
    public func checkAuthorizationStatus() async -> AuthorizationStatus {
        guard HKHealthStore.isHealthDataAvailable() else {
            authorizationStatus = .denied
            return authorizationStatus
        }
        
        let (readTypes, shareTypes) = getRequiredHealthKitTypes()
        let allTypes = Set(readTypes + shareTypes)
        
        var isAuthorized = true
        for type in allTypes {
            let status = healthStore.authorizationStatus(for: type)
            if status != .sharingAuthorized {
                isAuthorized = false
                break
            }
        }
        
        authorizationStatus = isAuthorized ? .authorized : .notDetermined
        return authorizationStatus
    }
    
    /// Requests full HealthKit authorization
    public func requestFullAuthorization() async throws {
        guard HKHealthStore.isHealthDataAvailable() else {
            throw AuthorizationError.healthKitNotAvailable
        }
        
        let (readTypes, shareTypes) = getRequiredHealthKitTypes()
        
        do {
            try await healthStore.requestAuthorization(toShare: Set(shareTypes), read: Set(readTypes))
            await checkAuthorizationStatus()
            
            if authorizationStatus != .authorized {
                let failedTypes = await getFailedAuthorizationTypes()
                throw AuthorizationError.authorizationDenied(type: failedTypes.joined(separator: ", "))
            }
        } catch {
            if error is AuthorizationError {
                throw error
            } else {
                throw AuthorizationError.unknown(error)
            }
        }
    }
    
    // MARK: - Private Helpers
    
    private func getRequiredHealthKitTypes() -> (read: [HKObjectType], share: [HKSampleType]) {
        let readTypes: [HKObjectType] = [
            HKQuantityType.quantityType(forIdentifier: .heartRate)!,
            HKQuantityType.quantityType(forIdentifier: .activeEnergyBurned)!,
            HKQuantityType.quantityType(forIdentifier: .distanceWalkingRunning)!,
            HKQuantityType.quantityType(forIdentifier: .distanceCycling)!,
            HKSeriesType.workoutRoute(),
            HKObjectType.workoutType()
        ]
        
        let shareTypes: [HKSampleType] = [
            HKQuantityType.quantityType(forIdentifier: .heartRate)!,
            HKQuantityType.quantityType(forIdentifier: .activeEnergyBurned)!,
            HKQuantityType.quantityType(forIdentifier: .distanceWalkingRunning)!,
            HKQuantityType.quantityType(forIdentifier: .distanceCycling)!,
            HKSeriesType.workoutRoute(),
            HKObjectType.workoutType()
        ]
        
        return (read: readTypes, share: shareTypes)
    }
    
    private func getFailedAuthorizationTypes() async -> [String] {
        let (readTypes, shareTypes) = getRequiredHealthKitTypes()
        let allTypes = Set(readTypes + shareTypes)
        
        var failedTypes: [String] = []
        for type in allTypes {
            let status = healthStore.authorizationStatus(for: type)
            if status != .sharingAuthorized {
                failedTypes.append(type.localizedDescription)
            }
        }
        
        return failedTypes
    }
}

private extension HKObjectType {
    var localizedDescription: String {
        switch self {
        case HKObjectType.quantityType(forIdentifier: .heartRate):
            return "Herzfrequenz"
        case HKObjectType.quantityType(forIdentifier: .activeEnergyBurned):
            return "Verbrannte Kalorien"
        case HKObjectType.quantityType(forIdentifier: .distanceWalkingRunning):
            return "Laufstrecke"
        case HKObjectType.quantityType(forIdentifier: .distanceCycling):
            return "Radfahrstrecke"
        case HKSeriesType.workoutRoute():
            return "GPS-Route"
        case HKObjectType.workoutType():
            return "Workouts"
        default:
            return "Unbekannter Typ"
        }
    }
}
