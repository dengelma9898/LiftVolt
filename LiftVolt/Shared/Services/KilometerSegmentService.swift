//
//  KilometerSegmentService.swift
//  LiftVolt
//
//  Created by LiftVolt Agent on 2025-10-06.
//

import Foundation
import CoreData
import Observation

@MainActor
@Observable
final class KilometerSegmentService {
    static let shared = KilometerSegmentService()
    
    private let context: NSManagedObjectContext
    private let preferencesService = PreferencesService.shared
    
    // Segment tracking state
    private var lastAnnouncedKilometer: Int = 0
    private var segmentStartDistance: Double = 0
    private var segmentStartTime: Date?
    private var currentWorkoutId: UUID?
    
    private init() {
        self.context = PersistenceController.shared.container.viewContext
    }
    
    // MARK: - Public API
    
    /// Startet die Kilometer-Segmentierung für ein Workout
    func startTracking(for workoutId: UUID) {
        self.currentWorkoutId = workoutId
        self.lastAnnouncedKilometer = 0
        self.segmentStartDistance = 0
        self.segmentStartTime = Date()
        
        print("[KilometerSegment] Started tracking for workout \(workoutId)")
    }
    
    /// Stoppt die Kilometer-Segmentierung
    func stopTracking() {
        guard let workoutId = currentWorkoutId else { return }
        
        // Finales Segment speichern falls unter 1km
        let currentDistance = getCurrentDistance(for: workoutId)
        if currentDistance > segmentStartDistance && currentDistance < 1000 {
            savePartialSegment(workoutId: workoutId, endDistance: currentDistance)
        }
        
        self.currentWorkoutId = nil
        self.lastAnnouncedKilometer = 0
        self.segmentStartDistance = 0
        self.segmentStartTime = nil
        
        print("[KilometerSegment] Stopped tracking")
    }
    
    /// Aktualisiert die Distanz und prüft auf Kilometer-Abschluss (Performance optimiert)
    func updateDistance(_ distance: Double, for workoutId: UUID) {
        guard workoutId == currentWorkoutId else { return }
        
        // Performance: Integer-Division für bessere Performance
        let currentKilometer = Int(distance / 1000)
        
        // Prüfe auf neuen Kilometer-Abschluss
        if currentKilometer > lastAnnouncedKilometer {
            let segmentIndex = lastAnnouncedKilometer + 1
            let endDistance = Double(currentKilometer) * 1000
            let endTime = Date()
            
            // Performance: Async Segment-Speicherung ohne await
            Task.detached {
                await self.saveCompletedSegment(
                    workoutId: workoutId,
                    segmentIndex: segmentIndex,
                    startDistance: self.segmentStartDistance,
                    endDistance: endDistance,
                    startTime: self.segmentStartTime ?? endTime,
                    endTime: endTime
                )
            }
            
            // Performance: State-Updates sofort
            lastAnnouncedKilometer = currentKilometer
            segmentStartDistance = endDistance
            segmentStartTime = endTime
            
            print("[KilometerSegment] Completed kilometer \(lastAnnouncedKilometer) at \(distance)m")
        }
    }
    
    // MARK: - Private Methods
    
    private func getCurrentDistance(for workoutId: UUID) -> Double {
        // Hole aktuelle Distanz aus der WorkoutSession
        let request: NSFetchRequest<WorkoutSession> = WorkoutSession.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", workoutId as CVarArg)
        request.fetchLimit = 1
        
        do {
            let sessions = try context.fetch(request)
            return sessions.first?.totalDistance ?? 0
        } catch {
            print("[KilometerSegment] Error fetching distance: \(error)")
            return 0
        }
    }
    
    private func saveCompletedSegment(
        workoutId: UUID,
        segmentIndex: Int,
        startDistance: Double,
        endDistance: Double,
        startTime: Date,
        endTime: Date
    ) {
        let segment = WorkoutSegment(context: context)
        segment.workoutId = workoutId
        segment.segmentIndex = Int32(segmentIndex)
        segment.startDate = startTime
        segment.endDate = endTime
        segment.duration = endTime.timeIntervalSince(startTime)
        segment.distance = endDistance - startDistance
        segment.avgPace = calculateAveragePace(distance: segment.distance, duration: segment.duration)
        segment.avgSpeed = calculateAverageSpeed(distance: segment.distance, duration: segment.duration)
        
        // Hole Durchschnittswerte für Herzfrequenz und Kalorien
        if let avgHeartRate = getAverageHeartRate(for: workoutId, from: startTime, to: endTime) {
            segment.avgHeartRate = avgHeartRate
        }
        
        if let calories = getCaloriesBurned(for: workoutId, from: startTime, to: endTime) {
            segment.calories = calories
        }
        
        do {
            try context.save()
            print("[KilometerSegment] Saved segment \(segmentIndex): \(segment.distance)m in \(segment.duration)s")
        } catch {
            print("[KilometerSegment] Error saving segment: \(error)")
        }
    }
    
    private func savePartialSegment(workoutId: UUID, endDistance: Double) {
        guard let startTime = segmentStartTime else { return }
        
        let segment = WorkoutSegment(context: context)
        segment.workoutId = workoutId
        segment.segmentIndex = Int32(lastAnnouncedKilometer + 1)
        segment.startDate = startTime
        segment.endDate = Date()
        segment.duration = Date().timeIntervalSince(startTime)
        segment.distance = endDistance - segmentStartDistance
        segment.avgPace = calculateAveragePace(distance: segment.distance, duration: segment.duration)
        segment.avgSpeed = calculateAverageSpeed(distance: segment.distance, duration: segment.duration)
        
        do {
            try context.save()
            print("[KilometerSegment] Saved partial segment: \(segment.distance)m")
        } catch {
            print("[KilometerSegment] Error saving partial segment: \(error)")
        }
    }
    
    private func calculateAveragePace(distance: Double, duration: TimeInterval) -> Double {
        guard distance > 0 && duration > 0 else { return 0 }
        // Pace in Sekunden pro Kilometer
        return duration / (distance / 1000)
    }
    
    private func calculateAverageSpeed(distance: Double, duration: TimeInterval) -> Double {
        guard distance > 0 && duration > 0 else { return 0 }
        // Geschwindigkeit in Metern pro Sekunde
        return distance / duration
    }
    
    private func getAverageHeartRate(for workoutId: UUID, from startTime: Date, to endTime: Date) -> Double? {
        // TODO: Implementiere HealthKit-Abfrage für Herzfrequenz-Durchschnitt
        // Für jetzt: Placeholder
        return nil
    }
    
    private func getCaloriesBurned(for workoutId: UUID, from startTime: Date, to endTime: Date) -> Double? {
        // TODO: Implementiere HealthKit-Abfrage für Kalorien
        // Für jetzt: Placeholder
        return nil
    }
}
