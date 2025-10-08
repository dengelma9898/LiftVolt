//
//  WorkoutSummaryBuilder.swift
//  LiftVolt
//
//  Created by LiftVolt Agent on 2025-09-29.
//

import Foundation
import HealthKit
import CoreData

public final class WorkoutSummaryBuilder {
    // MARK: - Singleton
    public static let shared = WorkoutSummaryBuilder()
    
    // MARK: - Dependencies
    private let context: NSManagedObjectContext
    private let healthStore = HKHealthStore()
    
    // MARK: - Initialization
    private init() {
        self.context = PersistenceController.shared.container.viewContext
    }
    
    // MARK: - Public API
    
    /// Erstellt eine Zusammenfassung aus WorkoutSession und WorkoutMetrics
    @MainActor
    public func buildSummary(for session: WorkoutSession) async throws -> WorkoutSummary {
        guard session.statusEnum == .completed else {
            throw WorkoutSummaryError.sessionNotCompleted
        }
        
        // Get all segments for this session
        let segments = try await getWorkoutSegments(for: session)
        
        // Calculate totals
        let totalDistance = session.totalDistance
        let totalDuration = session.totalDuration
        let averagePace = calculateAveragePace(distance: totalDistance, duration: totalDuration)
        
        // Calculate segment-based metrics
        let segmentSummaries = buildSegmentSummaries(from: segments)
        let averageHeartRate = calculateAverageHeartRate(from: segments, session: session)
        
        return WorkoutSummary(
            sessionId: session.id!,
            activityType: WorkoutActivityType(rawValue: session.activityType!)!,
            startDate: session.startDate!,
            endDate: session.endDate!,
            totalDistance: totalDistance,
            totalDuration: totalDuration,
            averagePace: averagePace,
            averageHeartRate: averageHeartRate,
            caloriesBurned: session.caloriesBurned,
            segmentSummaries: segmentSummaries,
            healthKitWorkoutId: session.healthKitIdentifier
        )
    }
    
    /// Berechnet Live-Metriken für die aktuelle Session
    @MainActor
    public func calculateLiveMetrics(for session: WorkoutSession) -> LiveWorkoutMetrics {
        let currentTime = Date()
        let duration = currentTime.timeIntervalSince(session.startDate!)
        
        let currentPace = session.totalDistance > 0 ? duration / session.totalDistance : nil
        
        return LiveWorkoutMetrics(
            currentDistance: session.totalDistance,
            currentDuration: duration,
            currentPace: currentPace,
            liveHeartRate: session.liveHeartRate,
            caloriesBurned: session.caloriesBurned
        )
    }
    
    // MARK: - Private Methods
    
    @MainActor
    private func getWorkoutSegments(for session: WorkoutSession) async throws -> [WorkoutSegment] {
        let request: NSFetchRequest<WorkoutSegment> = WorkoutSegment.fetchRequest()
        request.predicate = NSPredicate(format: "workoutId == %@", session.id! as CVarArg)
        request.sortDescriptors = [NSSortDescriptor(keyPath: \WorkoutSegment.segmentIndex, ascending: true)]
        
        return try context.fetch(request)
    }
    
    @MainActor
    private func buildSegmentSummaries(from segments: [WorkoutSegment]) -> [SegmentSummary] {
        // Berechne Gesamtdurchschnitt für Pace-Variation
        let averagePace = segments.reduce(0.0) { $0 + $1.avgPace } / Double(segments.count)
        
        return segments.map { segment in
            SegmentSummary(
                segmentIndex: Int(segment.segmentIndex),
                distance: segment.distance, 
                duration: segment.duration,
                pace: segment.avgPace,
                averageSpeed: segment.avgSpeed,
                averageHeartRate: segment.avgHeartRate,
                calories: segment.calories,
                cadence: segment.cadence,
                intensityZone: calculateIntensityZone(heartRate: segment.avgHeartRate),
                paceVariation: calculatePaceVariation(segmentPace: segment.avgPace, averagePace: averagePace)
            )
        }
    }
    
    private func calculateAveragePace(distance: Double, duration: TimeInterval) -> Double? {
        guard distance > 0 && duration > 0 else { return nil }
        return duration / distance // seconds per meter
    }
    
    private func calculateAverageHeartRate(from segments: [WorkoutSegment], session: WorkoutSession) -> Double? {
        // First try to get from segments
        let segmentHRs = segments.compactMap { $0.avgHeartRate > 0 ? $0.avgHeartRate : nil }
        if !segmentHRs.isEmpty {
            return segmentHRs.reduce(0, +) / Double(segmentHRs.count)
        }
        
        // Fall back to session average
        return session.averageHeartRate > 0 ? session.averageHeartRate : nil
    }
    
    private func calculateIntensityZone(heartRate: Double?) -> String? {
        guard let heartRate = heartRate, heartRate > 0 else { return nil }
        
        // Einfache Herzfrequenz-Zonen basierend auf Maximal-Herzfrequenz (220 - Alter)
        // Annahme: Durchschnittsalter 35 Jahre → Max-HF = 185 bpm
        let maxHeartRate = 185.0
        
        let zonePercentage = heartRate / maxHeartRate
        
        switch zonePercentage {
        case 0.0..<0.6:
            return "Zone 1"
        case 0.6..<0.7:
            return "Zone 2"
        case 0.7..<0.8:
            return "Zone 3"
        case 0.8..<0.9:
            return "Zone 4"
        case 0.9...1.0:
            return "Zone 5"
        default:
            return "Zone 5+"
        }
    }
    
    private func calculatePaceVariation(segmentPace: Double, averagePace: Double) -> Double? {
        guard segmentPace > 0 && averagePace > 0 else { return nil }
        
        // Berechne prozentuale Abweichung vom Durchschnitt
        let variation = ((segmentPace - averagePace) / averagePace) * 100
        return variation
    }
}

// MARK: - Supporting Types

public struct WorkoutSummary {
    public let sessionId: UUID
    public let activityType: WorkoutActivityType
    public let startDate: Date
    public let endDate: Date
    public let totalDistance: Double
    public let totalDuration: TimeInterval
    public let averagePace: Double?
    public let averageHeartRate: Double?
    public let caloriesBurned: Double?
    public let segmentSummaries: [SegmentSummary]
    public let healthKitWorkoutId: String?
}

public struct SegmentSummary {
    public let segmentIndex: Int
    public let distance: Double
    public let duration: TimeInterval
    public let pace: Double
    public let averageSpeed: Double
    public let averageHeartRate: Double?
    public let calories: Double?
    public let cadence: Double?
    public let intensityZone: String?
    public let paceVariation: Double?
}

public enum WorkoutSummaryError: LocalizedError {
    case sessionNotCompleted
    case noHealthKitData
    case calculationError
    
    public var errorDescription: String? {
        switch self {
        case .sessionNotCompleted:
            return "Workout-Session ist noch nicht abgeschlossen"
        case .noHealthKitData:
            return "Keine HealthKit-Daten verfügbar"
        case .calculationError:
            return "Fehler bei der Berechnung der Zusammenfassung"
        }
    }
}
