//
//  WorkoutHistoryStore.swift
//  LiftVolt
//
//  Created by LiftVolt Agent on 2025-09-29.
//  Core Data Fetches für Workout-Historie und Zusammenfassungen.
//

import Foundation
import CoreData
import Observation
import Combine

@Observable
@MainActor
public final class WorkoutHistoryStore {
    // MARK: - Singleton
    public static let shared = WorkoutHistoryStore()
    
    // MARK: - Dependencies
    private let context: NSManagedObjectContext
    private let summaryBuilder = WorkoutSummaryBuilder.shared
    private let logger = PrivacyLogger.shared
    
    // MARK: - Properties
    public private(set) var recentWorkouts: [WorkoutSession] = []
    public private(set) var isLoading: Bool = false
    public private(set) var lastError: Error?
    
    // MARK: - Publishers
    private let workoutsUpdatedSubject = PassthroughSubject<[WorkoutSession], Never>()
    public var workoutsUpdated: AnyPublisher<[WorkoutSession], Never> {
        workoutsUpdatedSubject.eraseToAnyPublisher()
    }
    
    // MARK: - Initialization
    private init() {
        self.context = PersistenceController.shared.container.viewContext
        
        // Setup Core Data change notifications
        setupNotifications()
        
        // Load initial data
        Task {
            await loadRecentWorkouts()
        }
    }
    
    // MARK: - Public API
    
    /// Lädt die letzten Workouts aus Core Data
    public func loadRecentWorkouts(limit: Int = 10) async {
        isLoading = true
        
        do {
            let request: NSFetchRequest<WorkoutSession> = WorkoutSession.fetchRequest()
            request.predicate = NSPredicate(format: "status == %@", WorkoutStatus.completed.rawValue)
            request.sortDescriptors = [
                NSSortDescriptor(keyPath: \WorkoutSession.startDate, ascending: false)
            ]
            request.fetchLimit = limit
            
            let sessions = try context.fetch(request)
            
            recentWorkouts = sessions
            workoutsUpdatedSubject.send(sessions)
            lastError = nil
            
        } catch {
            lastError = error
            logger.logError(error, context: "load_recent_workouts", category: .persistence)
        }
        
        isLoading = false
    }
    
    /// Lädt alle Workouts für einen bestimmten Zeitraum
    public func loadWorkouts(from startDate: Date, to endDate: Date) async -> [WorkoutSession] {
        let request: NSFetchRequest<WorkoutSession> = WorkoutSession.fetchRequest()
        request.predicate = NSPredicate(
            format: "status == %@ AND startDate >= %@ AND startDate <= %@",
            WorkoutStatus.completed.rawValue,
            startDate as NSDate,
            endDate as NSDate
        )
        request.sortDescriptors = [
            NSSortDescriptor(keyPath: \WorkoutSession.startDate, ascending: false)
        ]
        
        do {
            return try context.fetch(request)
        } catch {
            lastError = error
            logger.logError(error, context: "load_workouts_date_range", category: .persistence)
            return []
        }
    }
    
    /// Lädt alle Workouts für einen bestimmten Aktivitätstyp
    public func loadWorkouts(for activityType: WorkoutActivityType, limit: Int = 20) async -> [WorkoutSession] {
        let request: NSFetchRequest<WorkoutSession> = WorkoutSession.fetchRequest()
        request.predicate = NSPredicate(
            format: "status == %@ AND activityType == %@",
            WorkoutStatus.completed.rawValue,
            activityType.rawValue
        )
        request.sortDescriptors = [
            NSSortDescriptor(keyPath: \WorkoutSession.startDate, ascending: false)
        ]
        request.fetchLimit = limit
        
        do {
            return try context.fetch(request)
        } catch {
            lastError = error
            logger.logError(error, context: "load_workouts_activity_type", category: .persistence)
            return []
        }
    }
    
    /// Findet einen spezifischen Workout anhand der ID
    public func findWorkout(by id: UUID) async -> WorkoutSession? {
        let request: NSFetchRequest<WorkoutSession> = WorkoutSession.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
        request.fetchLimit = 1
        
        do {
            let sessions = try context.fetch(request)
            return sessions.first
        } catch {
            lastError = error
            print("Failed to find workout by ID: \(error)")
            return nil
        }
    }
    
    /// Lädt Workout-Metriken für eine Session
    public func loadMetrics(for session: WorkoutSession) async -> [WorkoutMetric] {
        guard let sessionId = session.id else { return [] }
        
        let request: NSFetchRequest<WorkoutMetric> = WorkoutMetric.fetchRequest()
        request.predicate = NSPredicate(format: "sessionId == %@", sessionId as CVarArg)
        request.sortDescriptors = [
            NSSortDescriptor(keyPath: \WorkoutMetric.segmentIndex, ascending: true)
        ]
        
        do {
            return try context.fetch(request)
        } catch {
            lastError = error
            print("Failed to load metrics for session: \(error)")
            return []
        }
    }
    
    /// Generiert eine Workout-Zusammenfassung mit allen Details
    public func generateWorkoutSummary(for session: WorkoutSession) async -> WorkoutSummary? {
        guard session.statusEnum == .completed else { return nil }
        
        do {
            return try await summaryBuilder.buildSummary(for: session)
        } catch {
            lastError = error
            print("Failed to generate workout summary: \(error)")
            return nil
        }
    }
    
    /// Lädt Workout-Statistiken für einen Zeitraum
    public func loadWorkoutStatistics(from startDate: Date, to endDate: Date) async -> WorkoutStatistics {
        let sessions = await loadWorkouts(from: startDate, to: endDate)
        return calculateStatistics(from: sessions)
    }
    
    /// Lädt Workout-Statistiken für einen Aktivitätstyp
    public func loadStatistics(for activityType: WorkoutActivityType, limit: Int = 50) async -> WorkoutStatistics {
        let sessions = await loadWorkouts(for: activityType, limit: limit)
        return calculateStatistics(from: sessions)
    }
    
    /// Löscht einen Workout aus der Historie
    public func deleteWorkout(_ session: WorkoutSession) async throws {
        context.delete(session)
        
        do {
            try context.save()
            await loadRecentWorkouts() // Refresh list
        } catch {
            context.rollback()
            throw error
        }
    }
    
    /// Aktualisiert die lokale Cache-Liste
    public func refreshCache() async {
        await loadRecentWorkouts()
    }
    
    // MARK: - Private Methods
    
    private func setupNotifications() {
        NotificationCenter.default.addObserver(
            forName: .NSManagedObjectContextObjectsDidChange,
            object: context,
            queue: .main
        ) { [weak self] notification in
            Task { @MainActor in
                await self?.handleCoreDataChange(notification)
            }
        }
    }
    
    @MainActor
    private func handleCoreDataChange(_ notification: Notification) async {
        guard let userInfo = notification.userInfo else { return }
        
        // Check if WorkoutSession entities were changed
        let insertedObjects = userInfo[NSInsertedObjectsKey] as? Set<NSManagedObject> ?? Set()
        let updatedObjects = userInfo[NSUpdatedObjectsKey] as? Set<NSManagedObject> ?? Set()
        let deletedObjects = userInfo[NSDeletedObjectsKey] as? Set<NSManagedObject> ?? Set()
        
        let allChangedObjects = insertedObjects.union(updatedObjects).union(deletedObjects)
        let hasWorkoutChanges = allChangedObjects.contains { $0 is WorkoutSession }
        
        if hasWorkoutChanges {
            // Refresh workout list
            await loadRecentWorkouts()
        }
    }
    
    private func calculateStatistics(from sessions: [WorkoutSession]) -> WorkoutStatistics {
        guard !sessions.isEmpty else {
            return WorkoutStatistics(
                totalWorkouts: 0,
                totalDistance: 0,
                totalDuration: 0,
                averagePace: 0,
                totalCalories: 0,
                averageHeartRate: 0
            )
        }
        
        let totalWorkouts = sessions.count
        let totalDistance = sessions.reduce(0) { $0 + $1.totalDistance }
        let totalDuration = sessions.reduce(0) { $0 + $1.totalDuration }
        let totalCalories = sessions.compactMap { $0.caloriesBurned }.reduce(0, +)
        
        let averagePace = totalDuration > 0 ? totalDistance / totalDuration : 0
        let averageHeartRate = sessions.compactMap { $0.averageHeartRate }.reduce(0, +) / Double(sessions.count)
        
        return WorkoutStatistics(
            totalWorkouts: totalWorkouts,
            totalDistance: totalDistance,
            totalDuration: totalDuration,
            averagePace: averagePace,
            totalCalories: totalCalories,
            averageHeartRate: averageHeartRate
        )
    }
}

// MARK: - Supporting Types

public struct WorkoutStatistics {
    public let totalWorkouts: Int
    public let totalDistance: Double // in meters
    public let totalDuration: TimeInterval // in seconds
    public let averagePace: Double // seconds per meter
    public let totalCalories: Double
    public let averageHeartRate: Double
    
    public var formattedDistance: String {
        if totalDistance < 1000 {
            return String(format: "%.0f m", totalDistance)
        } else {
            return String(format: "%.2f km", totalDistance / 1000)
        }
    }
    
    public var formattedDuration: String {
        let hours = Int(totalDuration) / 3600
        let minutes = Int(totalDuration) / 60 % 60
        let seconds = Int(totalDuration) % 60
        
        if hours > 0 {
            return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%02d:%02d", minutes, seconds)
        }
    }
    
    public var formattedPace: String {
        guard averagePace > 0 else { return "--:--" }
        
        let pacePerKm = averagePace * 1000.0
        let minutes = Int(pacePerKm) / 60
        let seconds = Int(pacePerKm) % 60
        return String(format: "%d:%02d min/km", minutes, seconds)
    }
    
    public var formattedCalories: String {
        return String(format: "%.0f kcal", totalCalories)
    }
    
    public var formattedHeartRate: String {
        return String(format: "%.0f bpm", averageHeartRate)
    }
}

// MARK: - Core Data Extensions

extension WorkoutSession {
}

extension WorkoutMetric {
    /// Convenience computed property for formatted pace
    public var formattedPace: String {
        guard pace > 0 else { return "--:--" }
        
        let minutes = Int(pace) / 60
        let seconds = Int(pace) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
    
    /// Convenience computed property for formatted distance
    public var formattedDistance: String {
        if distance < 1000 {
            return String(format: "%.0f m", distance)
        } else {
            return String(format: "%.2f km", distance / 1000)
        }
    }
}
