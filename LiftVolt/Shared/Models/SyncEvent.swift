import Foundation

// MARK: - SyncEvent Types

public enum SyncEventType: String, CaseIterable, Codable {
    case start = "start"
    case pause = "pause"
    case resume = "resume"
    case stopRequested = "stopRequested"
    case stopConfirmed = "stopConfirmed"
    case statusUpdate = "statusUpdate"
    case metricUpdate = "metricUpdate"
    case kilometerSegment = "kilometerSegment"
    case syncAck = "syncAck"
    
    var displayName: String {
        switch self {
        case .start:
            return "Training gestartet"
        case .pause:
            return "Training pausiert"
        case .resume:
            return "Training fortgesetzt"
        case .stopRequested:
            return "Stopp angefordert"
        case .stopConfirmed:
            return "Stopp bestätigt"
        case .statusUpdate:
            return "Status aktualisiert"
        case .metricUpdate:
            return "Metriken aktualisiert"
        case .kilometerSegment:
            return "Kilometer-Segment"
        case .syncAck:
            return "Sync bestätigt"
        }
    }
    
    var priority: Int {
        switch self {
        case .stopConfirmed:
            return 5
        case .stopRequested:
            return 4
        case .start:
            return 3
        case .pause, .resume:
            return 2
        case .statusUpdate, .metricUpdate, .kilometerSegment, .syncAck:
            return 1
        }
    }
    
    var requiresConfirmation: Bool {
        switch self {
        case .stopRequested:
            return true
        default:
            return false
        }
    }
}

// MARK: - SyncEvent

public struct SyncEvent: Codable, Identifiable, Equatable {
    public let id: UUID
    public let type: SyncEventType
    public let sourceDevice: DeviceType
    public let timestamp: Date
    public let workoutId: UUID
    public let payload: SyncEventPayload?
    
    public init(
        type: SyncEventType,
        sourceDevice: DeviceType,
        workoutId: UUID,
        payload: SyncEventPayload? = nil
    ) {
        self.id = UUID()
        self.type = type
        self.sourceDevice = sourceDevice
        self.timestamp = Date()
        self.workoutId = workoutId
        self.payload = payload
    }
    
    // MARK: - Validation
    
    public var isValid: Bool {
        // Check required fields
        if timestamp > Date() {
            return false // Future timestamp not allowed
        }
        
        // Validate payload if present
        if let payload = payload {
            return payload.isValid
        }
        
        return true
    }
    
    public var age: TimeInterval {
        return Date().timeIntervalSince(timestamp)
    }
    
    public var isStale: Bool {
        return age > 60.0 // Events older than 1 minute are stale
    }
    
    // MARK: - Convenience Initializers
    
    public static func start(
        sourceDevice: DeviceType,
        workoutId: UUID,
        activityType: WorkoutActivityType
    ) -> SyncEvent {
        let payload = SyncEventPayload.start(activityType: activityType)
        return SyncEvent(
            type: .start,
            sourceDevice: sourceDevice,
            workoutId: workoutId,
            payload: payload
        )
    }
    
    public static func pause(
        sourceDevice: DeviceType,
        workoutId: UUID
    ) -> SyncEvent {
        return SyncEvent(
            type: .pause,
            sourceDevice: sourceDevice,
            workoutId: workoutId
        )
    }
    
    public static func resume(
        sourceDevice: DeviceType,
        workoutId: UUID
    ) -> SyncEvent {
        return SyncEvent(
            type: .resume,
            sourceDevice: sourceDevice,
            workoutId: workoutId
        )
    }
    
    public static func stopRequested(
        sourceDevice: DeviceType,
        workoutId: UUID
    ) -> SyncEvent {
        return SyncEvent(
            type: .stopRequested,
            sourceDevice: sourceDevice,
            workoutId: workoutId
        )
    }
    
    public static func stopConfirmed(
        sourceDevice: DeviceType,
        workoutId: UUID,
        finalMetrics: WorkoutSummaryMetrics
    ) -> SyncEvent {
        let payload = SyncEventPayload.stopConfirmed(metrics: finalMetrics)
        return SyncEvent(
            type: .stopConfirmed,
            sourceDevice: sourceDevice,
            workoutId: workoutId,
            payload: payload
        )
    }
    
    public static func metricUpdate(
        sourceDevice: DeviceType,
        workoutId: UUID,
        metrics: LiveWorkoutMetrics
    ) -> SyncEvent {
        let payload = SyncEventPayload.metricUpdate(metrics: metrics)
        return SyncEvent(
            type: .metricUpdate,
            sourceDevice: sourceDevice,
            workoutId: workoutId,
            payload: payload
        )
    }
    
    public static func statusUpdate(
        sourceDevice: DeviceType,
        workoutId: UUID,
        status: WorkoutStatus
    ) -> SyncEvent {
        let payload = SyncEventPayload.statusUpdate(status: status)
        return SyncEvent(
            type: .statusUpdate,
            sourceDevice: sourceDevice,
            workoutId: workoutId,
            payload: payload
        )
    }
    
    public static func kilometerSegment(
        sourceDevice: DeviceType,
        workoutId: UUID,
        segment: WorkoutSegmentData
    ) -> SyncEvent {
        let payload = SyncEventPayload.kilometerSegment(segment: segment)
        return SyncEvent(
            type: .kilometerSegment,
            sourceDevice: sourceDevice,
            workoutId: workoutId,
            payload: payload
        )
    }
    
    public static func syncAck(
        sourceDevice: DeviceType,
        workoutId: UUID,
        acknowledgedEventId: UUID
    ) -> SyncEvent {
        let payload = SyncEventPayload.syncAck(acknowledgedEventId: acknowledgedEventId)
        return SyncEvent(
            type: .syncAck,
            sourceDevice: sourceDevice,
            workoutId: workoutId,
            payload: payload
        )
    }
}

// MARK: - SyncEvent Payload

public enum SyncEventPayload: Codable, Equatable {
    case start(activityType: WorkoutActivityType)
    case statusUpdate(status: WorkoutStatus)
    case metricUpdate(metrics: LiveWorkoutMetrics)
    case kilometerSegment(segment: WorkoutSegmentData)
    case stopConfirmed(metrics: WorkoutSummaryMetrics)
    case syncAck(acknowledgedEventId: UUID)
    
    var isValid: Bool {
        switch self {
        case .start(let activityType):
            return WorkoutActivityType.allCases.contains(activityType)
        case .statusUpdate(let status):
            return WorkoutStatus.allCases.contains(status)
        case .metricUpdate(let metrics):
            return metrics.isValid
        case .kilometerSegment(let segment):
            return segment.isValid
        case .stopConfirmed(let metrics):
            return metrics.isValid
        case .syncAck:
            return true
        }
    }
}

// MARK: - Workout Segment Data

public struct WorkoutSegmentData: Codable, Equatable {
    public let segmentIndex: Int
    public let avgPace: Double
    public let avgHeartRate: Double
    public let duration: TimeInterval
    public let distance: Double
    public let startDate: Date
    public let endDate: Date
    
    public init(
        segmentIndex: Int,
        avgPace: Double,
        avgHeartRate: Double,
        duration: TimeInterval,
        distance: Double,
        startDate: Date,
        endDate: Date
    ) {
        self.segmentIndex = segmentIndex
        self.avgPace = avgPace
        self.avgHeartRate = avgHeartRate
        self.duration = duration
        self.distance = distance
        self.startDate = startDate
        self.endDate = endDate
    }
    
    public var isValid: Bool {
        return segmentIndex > 0 && 
               avgPace > 0 && 
               avgHeartRate > 0 && 
               duration > 0 && 
               distance > 0 && 
               startDate < endDate
    }
}

// MARK: - Live Workout Metrics

public struct LiveWorkoutMetrics: Codable, Equatable {
    public let currentDistance: Double
    public let currentDuration: TimeInterval
    public let currentPace: Double?
    public let liveHeartRate: Double?
    public let caloriesBurned: Double?
    
    public init(
        currentDistance: Double,
        currentDuration: TimeInterval,
        currentPace: Double? = nil,
        liveHeartRate: Double? = nil,
        caloriesBurned: Double? = nil
    ) {
        self.currentDistance = currentDistance
        self.currentDuration = currentDuration
        self.currentPace = currentPace
        self.liveHeartRate = liveHeartRate
        self.caloriesBurned = caloriesBurned
    }
    
    public var isValid: Bool {
        if currentDistance < 0 || currentDuration < 0 {
            return false
        }
        
        if let pace = currentPace, pace < 0 {
            return false
        }
        
        if let heartRate = liveHeartRate, heartRate < 40 || heartRate > 220 {
            return false
        }
        
        if let calories = caloriesBurned, calories < 0 {
            return false
        }
        
        return true
    }
}

// MARK: - Workout Summary Metrics

public struct WorkoutSummaryMetrics: Codable, Equatable {
    public let totalDistance: Double
    public let totalDuration: TimeInterval
    public let averagePace: Double?
    public let averageHeartRate: Double?
    public let caloriesBurned: Double?
    public let segmentCount: Int

    public init(
        totalDistance: Double,
        totalDuration: TimeInterval,
        averagePace: Double? = nil,
        averageHeartRate: Double? = nil,
        caloriesBurned: Double? = nil,
        segmentCount: Int = 0
    ) {
        self.totalDistance = totalDistance
        self.totalDuration = totalDuration
        self.averagePace = averagePace
        self.averageHeartRate = averageHeartRate
        self.caloriesBurned = caloriesBurned
        self.segmentCount = segmentCount
    }
    
    public var isValid: Bool {
        // Distanz darf 0 sein (z. B. kurzer Test/Indoor ohne Distanz); nur < 0 ist ungültig
        if totalDistance < 0 || totalDuration <= 0 {
            return false
        }
        
        if let pace = averagePace, pace < 0 {
            return false
        }
        
        if let heartRate = averageHeartRate, heartRate < 40 || heartRate > 220 {
            return false
        }
        
        if let calories = caloriesBurned, calories < 0 {
            return false
        }
        
        if segmentCount < 0 {
            return false
        }
        
        return true
    }
}

// MARK: - SyncEvent Collections

public struct SyncEventCollection: Codable {
    public let events: [SyncEvent]
    public let sourceDevice: DeviceType
    public let collectionTimestamp: Date
    
    public init(events: [SyncEvent], sourceDevice: DeviceType) {
        self.events = events
        self.sourceDevice = sourceDevice
        self.collectionTimestamp = Date()
    }
    
    public var sortedEvents: [SyncEvent] {
        return events.sorted { first, second in
            if first.type.priority != second.type.priority {
                return first.type.priority > second.type.priority
            }
            return first.timestamp < second.timestamp
        }
    }
    
    public var highestPriorityEvent: SyncEvent? {
        return sortedEvents.first
    }
    
    public func events(ofType type: SyncEventType) -> [SyncEvent] {
        return events.filter { $0.type == type }
    }
    
    public func events(for workoutId: UUID) -> [SyncEvent] {
        return events.filter { $0.workoutId == workoutId }
    }
    
    public var hasConflicts: Bool {
        let eventsByType = Dictionary(grouping: events) { $0.type }
        
        // Check for conflicting events of the same type but different sources
        for (_, eventsOfType) in eventsByType {
            let devices = Set(eventsOfType.map { $0.sourceDevice })
            if devices.count > 1 {
                return true
            }
        }
        
        return false
    }
}

// MARK: - Comparable for Sorting

extension SyncEvent: Comparable {
    public static func < (lhs: SyncEvent, rhs: SyncEvent) -> Bool {
        if lhs.type.priority != rhs.type.priority {
            return lhs.type.priority > rhs.type.priority
        }
        return lhs.timestamp < rhs.timestamp
    }
}

