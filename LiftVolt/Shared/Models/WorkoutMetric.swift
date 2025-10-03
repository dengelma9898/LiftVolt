import Foundation
import CoreData

// MARK: - WorkoutMetric Extension

extension WorkoutMetric {
    
    // MARK: - Validation Constants
    
    private static let minSegmentDistance: Double = 500.0  // 0.5 km in meters
    private static let maxSegmentDistance: Double = 1500.0 // 1.5 km in meters
    private static let minValidPace: Double = 30.0         // 30 seconds per km (very fast)
    private static let maxValidPace: Double = 1800.0       // 30 minutes per km (very slow)
    
    // MARK: - Computed Properties
    
    public var paceFormatted: String {
        guard pace > 0 else {
            return "--:--"
        }
        
        let minutes = Int(pace) / 60
        let seconds = Int(pace) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
    
    public var distanceFormatted: String {
        let formatter = MeasurementFormatter()
        formatter.unitOptions = .providedUnit
        formatter.numberFormatter.maximumFractionDigits = 2
        
        let distanceMeasurement = Measurement(value: distance, unit: UnitLength.meters)
        
        if distance >= 1000 {
            return formatter.string(from: distanceMeasurement.converted(to: .kilometers))
        } else {
            return formatter.string(from: distanceMeasurement)
        }
    }
    
    public var durationFormatted: String {
        let hours = Int(duration) / 3600
        let minutes = Int(duration) % 3600 / 60
        let seconds = Int(duration) % 60
        
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%d:%02d", minutes, seconds)
        }
    }
    
    public var averageHeartRateFormatted: String {
        guard averageHeartRate > 0 else {
            return "--"
        }
        return String(format: "%.0f bpm", averageHeartRate)
    }
    
    // MARK: - Validation Methods
    
    public func validateDistance() -> Bool {
        return distance >= Self.minSegmentDistance && distance <= Self.maxSegmentDistance
    }
    
    public func validatePace() -> Bool {
        return pace >= Self.minValidPace && pace <= Self.maxValidPace
    }
    
    public func validateSegmentIndex() -> Bool {
        return segmentIndex > 0
    }
    
    public func validateDuration() -> Bool {
        return duration > 0
    }
    
    public func validateHeartRate() -> Bool {
        guard averageHeartRate > 0 else {
            return true // Optional field - 0 means not set
        }
        return averageHeartRate >= 40.0 && averageHeartRate <= 220.0 // Reasonable HR range
    }
    
    public func isValid() -> Bool {
        return validateDistance() &&
               validatePace() &&
               validateSegmentIndex() &&
               validateDuration() &&
               validateHeartRate()
    }
    
    // MARK: - Calculation Helpers
    
    public nonisolated static func calculatePace(distance: Double, duration: TimeInterval) -> Double {
        guard distance > 0 && duration > 0 else { return 0 }
        
        // Calculate pace as seconds per kilometer
        let distanceInKm = distance / 1000.0
        return duration / distanceInKm
    }
    
    public nonisolated static func calculateSpeed(distance: Double, duration: TimeInterval) -> Double {
        guard duration > 0 else { return 0 }
        
        // Calculate speed as meters per second
        return distance / duration
    }
    
    @MainActor public func updatePaceFromDistanceAndDuration() {
        pace = Self.calculatePace(distance: distance, duration: duration)
    }
    
    // MARK: - GPS Tolerance Validation
    
    public func isWithinGPSTolerance() -> Bool {
        // Allow for GPS inaccuracies - segments between 0.8km and 1.2km are acceptable
        let tolerantMinDistance: Double = 800.0  // 0.8 km
        let tolerantMaxDistance: Double = 1200.0 // 1.2 km
        
        return distance >= tolerantMinDistance && distance <= tolerantMaxDistance
    }
    
    // MARK: - Segment Analysis
    
    public var paceCategory: PaceCategory {
        switch pace {
        case 0..<240:       // Under 4 min/km
            return .veryFast
        case 240..<300:     // 4-5 min/km
            return .fast
        case 300..<360:     // 5-6 min/km
            return .moderate
        case 360..<480:     // 6-8 min/km
            return .slow
        default:            // Over 8 min/km
            return .verySlow
        }
    }
    
    public enum PaceCategory: String, CaseIterable {
        case veryFast = "very_fast"
        case fast = "fast"
        case moderate = "moderate"
        case slow = "slow"
        case verySlow = "very_slow"
        
        var displayName: String {
            switch self {
            case .veryFast:
                return "Sehr schnell"
            case .fast:
                return "Schnell"
            case .moderate:
                return "Moderat"
            case .slow:
                return "Langsam"
            case .verySlow:
                return "Sehr langsam"
            }
        }
        
        var color: String {
            switch self {
            case .veryFast:
                return "red"
            case .fast:
                return "orange"
            case .moderate:
                return "green"
            case .slow:
                return "blue"
            case .verySlow:
                return "purple"
            }
        }
    }
    
    // MARK: - Data Quality
    
    public var dataQuality: DataQuality {
        var issues: [DataQualityIssue] = []
        
        if !validateDistance() {
            issues.append(.invalidDistance)
        }
        
        if !validatePace() {
            issues.append(.invalidPace)
        }
        
        if !validateDuration() {
            issues.append(.invalidDuration)
        }
        
        if !validateHeartRate() {
            issues.append(.invalidHeartRate)
        }
        
        if !isWithinGPSTolerance() {
            issues.append(.gpsInaccuracy)
        }
        
        return DataQuality(issues: issues)
    }
    
    public struct DataQuality {
        public let issues: [DataQualityIssue]
        
        public var isGood: Bool {
            return issues.isEmpty
        }
        
        public var hasWarnings: Bool {
            return issues.contains { $0.severity == .warning }
        }
        
        public var hasErrors: Bool {
            return issues.contains { $0.severity == .error }
        }
    }
    
    public enum DataQualityIssue {
        case invalidDistance
        case invalidPace
        case invalidDuration
        case invalidHeartRate
        case gpsInaccuracy
        
        var severity: Severity {
            switch self {
            case .invalidDistance, .invalidDuration:
                return .error
            case .invalidPace, .invalidHeartRate:
                return .warning
            case .gpsInaccuracy:
                return .info
            }
        }
        
        enum Severity {
            case info, warning, error
        }
    }
    
    // MARK: - Core Data Lifecycle  
    // Note: In Swift 6 and iOS 26/watchOS 26, Core Data lifecycle methods
    // must be nonisolated to work with actor isolation properly
    
    nonisolated public override func awakeFromInsert() {
        super.awakeFromInsert()
        
        // Set defaults on the context's queue (Main Queue for viewContext)
        if let context = self.managedObjectContext {
            let oid = self.objectID
            context.perform {
                guard let obj = try? context.existingObject(with: oid) as? WorkoutMetric else { return }
                if obj.id == nil {
                    obj.id = UUID()
                }
                if obj.distance > 0 && obj.duration > 0 && obj.pace == 0 {
                    let pace = Self.calculatePace(distance: obj.distance, duration: obj.duration)
                    obj.pace = pace
                }
            }
        }
    }
    
    nonisolated public override func willSave() {
        super.willSave()
        
        // Auto-update pace when distance or duration changes
        if hasChanges && (changedValues()["distance"] != nil || changedValues()["duration"] != nil) {
            if let context = self.managedObjectContext {
                let oid = self.objectID
                context.perform {
                    guard let obj = try? context.existingObject(with: oid) as? WorkoutMetric else { return }
                    if obj.distance > 0 && obj.duration > 0 {
                        let pace = Self.calculatePace(distance: obj.distance, duration: obj.duration)
                        obj.pace = pace
                    }
                }
            }
        }
    }
}

// MARK: - Identifiable Conformance
// Note: Core Data automatically generates Identifiable conformance

// MARK: - Comparable for Sorting

extension WorkoutMetric: Comparable {
    public static func < (lhs: WorkoutMetric, rhs: WorkoutMetric) -> Bool {
        return lhs.segmentIndex < rhs.segmentIndex
    }
}
