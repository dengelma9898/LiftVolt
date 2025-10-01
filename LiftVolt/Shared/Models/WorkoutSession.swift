import Foundation
import CoreData
import HealthKit

// MARK: - Support for Swift 6 Concurrency and iOS 26/watchOS 26

// MARK: - Enums for WorkoutSession

public enum WorkoutActivityType: String, CaseIterable, Codable {
    case running = "running"
    case cycling = "cycling"
    case hiking = "hiking"
    case walking = "walking"
    case strength = "strength"
    case yoga = "yoga"
    case swimming = "swimming"
    
    var hkWorkoutActivityType: HKWorkoutActivityType {
        switch self {
        case .running:
            return .running
        case .cycling:
            return .cycling
        case .hiking:
            return .hiking
        case .walking:
            return .walking
        case .strength:
            return .traditionalStrengthTraining
        case .yoga:
            return .yoga
        case .swimming:
            return .swimming
        }
    }
    
    var displayName: String {
        switch self {
        case .running:
            return "Laufen"
        case .cycling:
            return "Radfahren"
        case .hiking:
            return "Wandern"
        case .walking:
            return "Gehen"
        case .strength:
            return "Krafttraining"
        case .yoga:
            return "Yoga"
        case .swimming:
            return "Schwimmen"
        }
    }
}

// Standard-Ortungsprofil für Aktivitäten
extension WorkoutActivityType {
    var defaultLocationType: HKWorkoutSessionLocationType {
        switch self {
        case .running, .cycling, .hiking, .walking:
            return .outdoor
        case .strength, .yoga, .swimming:
            return .indoor
        }
    }
}

public enum WorkoutStatus: String, CaseIterable, Codable {
    case planned = "planned"
    case active = "active"
    case paused = "paused"
    case completed = "completed"
    case cancelled = "cancelled"
    
    var canTransitionTo: [WorkoutStatus] {
        switch self {
        case .planned:
            return [.active, .cancelled]
        case .active:
            return [.paused, .completed, .cancelled]
        case .paused:
            return [.active, .completed, .cancelled]
        case .completed, .cancelled:
            return [] // Terminal states
        }
    }
}

public enum DeviceType: String, CaseIterable, Codable {
    case watch = "watch"
    case phone = "phone"
    
    var displayName: String {
        switch self {
        case .watch:
            return "Apple Watch"
        case .phone:
            return "iPhone"
        }
    }
}

// MARK: - WorkoutSession Extension

extension WorkoutSession {
    
    // MARK: - Computed Properties
    
    public var activityTypeEnum: WorkoutActivityType {
        get {
            return WorkoutActivityType(rawValue: activityType ?? "") ?? .running
        }
        set {
            activityType = newValue.rawValue
        }
    }
    
    public var statusEnum: WorkoutStatus {
        get {
            return WorkoutStatus(rawValue: status ?? "") ?? .planned
        }
        set {
            status = newValue.rawValue
        }
    }
    
    public var originDeviceEnum: DeviceType {
        get {
            return DeviceType(rawValue: originDevice ?? "") ?? .phone
        }
        set {
            originDevice = newValue.rawValue
        }
    }
    
    public var lastControlDeviceEnum: DeviceType {
        get {
            return DeviceType(rawValue: lastControlDevice ?? "") ?? .phone
        }
        set {
            lastControlDevice = newValue.rawValue
        }
    }
    
    // MARK: - Validation Methods
    
    public func canTransition(to newStatus: WorkoutStatus) -> Bool {
        return statusEnum.canTransitionTo.contains(newStatus)
    }
    
    public func validateStatus() -> Bool {
        guard let endDate = endDate else {
            // Active or paused workouts should not have end date
            return statusEnum != .completed
        }
        
        guard let startDate = startDate else {
            return false
        }
        
        // Completed workouts must have end date after start date
        return endDate >= startDate && statusEnum == .completed
    }
    
    public func canBeControlledBy(device: DeviceType) -> Bool {
        // Watch-originated workouts can only be stopped by watch
        if originDeviceEnum == .watch && statusEnum != .completed {
            return device == .watch || statusEnum != .completed
        }
        return true
    }
    
    // MARK: - Convenience Methods
    
    public var duration: TimeInterval {
        guard let startDate = startDate else { return 0 }
        let endTime = endDate ?? Date()
        return endTime.timeIntervalSince(startDate)
    }
    
    public var isActive: Bool {
        return statusEnum == .active
    }
    
    public var isPaused: Bool {
        return statusEnum == .paused
    }
    
    public var isCompleted: Bool {
        return statusEnum == .completed
    }
    
    public var averagePaceFormatted: String {
        guard averagePace > 0 else {
            return "--:--"
        }
        
        let minutes = Int(averagePace) / 60
        let seconds = Int(averagePace) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
    
    public var totalDistanceFormatted: String {
        let formatter = MeasurementFormatter()
        formatter.unitOptions = .providedUnit
        formatter.numberFormatter.maximumFractionDigits = 2
        
        let distance = Measurement(value: totalDistance, unit: UnitLength.meters)
        
        if totalDistance >= 1000 {
            return formatter.string(from: distance.converted(to: .kilometers))
        } else {
            return formatter.string(from: distance)
        }
    }
    
    // MARK: - State Management
    
    public func startWorkout(device: DeviceType) {
        guard statusEnum == .planned else { return }
        
        statusEnum = .active
        originDeviceEnum = device
        lastControlDeviceEnum = device
        startDate = Date()
        
        // Reset live heart rate for active session
        if statusEnum == .completed {
            liveHeartRate = 0
        }
    }
    
    public func pauseWorkout(device: DeviceType) {
        guard statusEnum == .active && canBeControlledBy(device: device) else { return }
        
        statusEnum = .paused
        lastControlDeviceEnum = device
    }
    
    public func resumeWorkout(device: DeviceType) {
        guard statusEnum == .paused && canBeControlledBy(device: device) else { return }
        
        statusEnum = .active
        lastControlDeviceEnum = device
    }
    
    public func completeWorkout(device: DeviceType) {
        guard statusEnum != .completed && canBeControlledBy(device: device) else { return }
        
        statusEnum = .completed
        lastControlDeviceEnum = device
        endDate = Date()
        
        // Move live heart rate to average and clear live value
        if liveHeartRate > 0 {
            averageHeartRate = liveHeartRate
            liveHeartRate = 0
        }
    }
    
    public func cancelWorkout(device: DeviceType) {
        guard statusEnum != .completed && statusEnum != .cancelled else { return }
        
        statusEnum = .cancelled
        lastControlDeviceEnum = device
        endDate = Date()
        liveHeartRate = 0
    }
    
    // MARK: - Core Data Lifecycle
    // Note: In Swift 6 and iOS 26/watchOS 26, Core Data lifecycle methods
    // must be nonisolated to work with actor isolation properly
    
    nonisolated public override func awakeFromInsert() {
        super.awakeFromInsert()
        
        // Set default values asynchronously on MainActor if needed
        Task { @MainActor in
            if self.id == nil {
                self.id = UUID()
            }
            
            if self.startDate == nil {
                self.startDate = Date()
            }
            
            if self.status == nil {
                self.statusEnum = .planned
            }
            
            if self.originDevice == nil {
                self.originDeviceEnum = .phone
            }
            
            if self.lastControlDevice == nil {
                self.lastControlDeviceEnum = .phone
            }
        }
    }
}

// MARK: - Identifiable Conformance
// Note: Core Data automatically generates Identifiable conformance
