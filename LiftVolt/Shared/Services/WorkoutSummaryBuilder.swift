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
    public func buildSummary(for session: WorkoutSession) async throws -> WorkoutSummary {
        guard session.statusEnum == .completed else {
            throw WorkoutSummaryError.sessionNotCompleted
        }
        
        // Get all metrics for this session
        let metrics = await getWorkoutMetrics(for: session)
        
        // Calculate totals
        let totalDistance = session.totalDistance
        let totalDuration = session.totalDuration
        let averagePace = calculateAveragePace(distance: totalDistance, duration: totalDuration)
        
        // Calculate segment-based metrics
        let segmentSummaries = await buildSegmentSummaries(from: metrics)
        let averageHeartRate = calculateAverageHeartRate(from: metrics, session: session)
        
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
    
    private func getWorkoutMetrics(for session: WorkoutSession) async -> [WorkoutMetric] {
        let request: NSFetchRequest<WorkoutMetric> = WorkoutMetric.fetchRequest()
        // Filter über Relationship statt nicht vorhandenem Feld "sessionId"
        request.predicate = NSPredicate(format: "session == %@", session)
        request.sortDescriptors = [NSSortDescriptor(keyPath: \WorkoutMetric.segmentIndex, ascending: true)]
        
        do {
            return try context.fetch(request)
        } catch {
            print("Failed to fetch workout metrics: \(error)")
            return []
        }
    }
    
    private func buildSegmentSummaries(from metrics: [WorkoutMetric]) async -> [SegmentSummary] {
        return metrics.map { metric in
            SegmentSummary(
                segmentIndex: Int(metric.segmentIndex),
                distance: metric.distance, 
                duration: metric.duration,
                pace: metric.pace,
                averageHeartRate: metric.averageHeartRate
            )
        }
    }
    
    private func calculateAveragePace(distance: Double, duration: TimeInterval) -> Double? {
        guard distance > 0 && duration > 0 else { return nil }
        return duration / distance // seconds per meter
    }
    
    private func calculateAverageHeartRate(from metrics: [WorkoutMetric], session: WorkoutSession) -> Double? {
        // First try to get from segments
        let segmentHRs = metrics.compactMap { $0.averageHeartRate > 0 ? $0.averageHeartRate : nil }
        if !segmentHRs.isEmpty {
            return segmentHRs.reduce(0, +) / Double(segmentHRs.count)
        }
        
        // Fall back to session average
        return session.averageHeartRate > 0 ? session.averageHeartRate : nil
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
    public let averageHeartRate: Double?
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
