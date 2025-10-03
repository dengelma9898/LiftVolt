//
//  WorkoutSessionViewModel.swift
//  LiftVolt (Watch) Watch App
//
//  Created by LiftVolt Agent on 2025-09-29.
//

import Foundation
import HealthKit
import WorkoutKit
import Observation
import os.log
import Combine

#if os(watchOS)
// Import for watchOS-specific types
#endif

/// watchOS-specific workout session view model
@Observable
@MainActor
public final class WorkoutSessionViewModel {
    
    // MARK: - State Properties
    public private(set) var isActive: Bool = false
    public private(set) var isPaused: Bool = false
    public private(set) var isLoading: Bool = false
    public private(set) var errorMessage: String?
    
    // MARK: - Workout Data
    public private(set) var currentActivity: HKWorkoutActivityType?
    public private(set) var elapsedTime: TimeInterval = 0
    public private(set) var heartRate: Double = 0
    public private(set) var activeEnergy: Double = 0
    public private(set) var distance: Double = 0
    
    // MARK: - Private Properties
    private var workoutSession: HKWorkoutSession?
    private var builder: HKLiveWorkoutBuilder?
    private let healthStore = HKHealthStore()
    private var startDate: Date?
    private var workoutId: UUID?
    
    // Real-time data queries
    private var heartRateQuery: HKQuery?
    private var distanceQuery: HKQuery?
    private var activeEnergyQuery: HKQuery?
    private var distanceAnchor: HKQueryAnchor?
    private var metricsUpdateTimer: Timer?
    private var snapshotObserver: Any?
    private var pauseStartDate: Date?
    private var accumulatedPause: TimeInterval = 0
    
    // Privacy-safe logging
    private let logger = Logger(subsystem: "com.liftvolt.app", category: "WorkoutSession")
    
    // MARK: - Public API
    
    /// Start a new workout session
    public func startWorkout(activityType: HKWorkoutActivityType) async {
        #if !os(watchOS)
        logger.warning("⚠️ Workout sessions are only supported on watchOS")
        errorMessage = "Workout sessions are only supported on watchOS"
        return
        #endif
        logger.info("🏃‍♂️ Starting workout session...")
        
        guard !isActive else { 
            logger.warning("⚠️ Workout already active, ignoring start request")
            return 
        }
        
        logger.info("📱 Setting loading state...")
        isLoading = true
        errorMessage = nil
        
        do {
            logger.info("⚙️ Creating workout configuration...")
            let configuration = HKWorkoutConfiguration()
            configuration.activityType = activityType
            configuration.locationType = .outdoor
            logger.info("✅ Configuration created for activity type")
            
            #if os(watchOS)
            logger.info("🏗️ Creating HKWorkoutSession...")
            let session = try HKWorkoutSession(healthStore: healthStore, configuration: configuration)
            let builder = session.associatedWorkoutBuilder()
            logger.info("✅ Session and builder created")
            #else
            throw NSError(domain: "WorkoutError", code: 1, userInfo: [NSLocalizedDescriptionKey: "Workout sessions are only supported on watchOS"])
            #endif
            
            #if os(watchOS)
            // Set up data collection
            logger.info("📊 Setting up data collection...")
            builder.dataSource = HKLiveWorkoutDataSource(healthStore: healthStore, workoutConfiguration: configuration)
            logger.info("✅ Data source configured")
            
            // Start the session
            logger.info("🚀 Starting workout session...")
            let startDate = Date()
            try await session.startActivity(with: startDate)
            logger.info("✅ Session activity started")
            
            try await builder.beginCollection(at: startDate)
            logger.info("✅ Data collection started")
            #endif
            
            #if os(watchOS)
            // Update state
            logger.info("🔄 Updating view model state...")
            self.workoutSession = session
            self.builder = builder
            self.currentActivity = activityType
            self.distance = 0
            self.distanceAnchor = nil
            self.startDate = startDate
            self.isActive = true
            self.isPaused = false
            self.workoutId = UUID()
            self.accumulatedPause = 0
            self.pauseStartDate = nil
            logger.info("✅ Workout session successfully started and active")
            
            // Start real-time data collection
            logger.info("📊 Starting real-time metrics collection...")
            await startRealTimeDataCollection()
            logger.info("✅ Real-time metrics collection started")

            // Send sync start event to iOS
            if let wid = self.workoutId, let activity = self.currentActivity {
                let mapped: WorkoutActivityType
                switch activity {
                case .running: mapped = .running
                case .cycling: mapped = .cycling
                case .hiking: mapped = .hiking
                case .walking: mapped = .walking
                case .traditionalStrengthTraining: mapped = .strength
                case .yoga: mapped = .yoga
                case .swimming: mapped = .swimming
                default: mapped = .running
                }
                WatchSyncService.shared.sendStart(workoutId: wid, activity: mapped)
            }
            #endif
            
        } catch {
            logger.error("❌ Failed to start workout: \(error.localizedDescription)")
            errorMessage = "Workout konnte nicht gestartet werden: \(error.localizedDescription)"
        }
        
        logger.info("🏁 Setting loading to false...")
        isLoading = false
        logger.info("📊 Final state - isActive: \(self.isActive), isLoading: \(self.isLoading)")

        // Observe snapshot requests from iOS
        snapshotObserver = NotificationCenter.default.addObserver(forName: .watchSyncSnapshotRequested, object: nil, queue: .main) { [weak self] notif in
            guard let self = self, let wid = notif.object as? UUID, wid == self.workoutId else { return }
            let pace = (self.distance > 0 && self.elapsedTime > 0) ? (self.elapsedTime / max(self.distance, 0.001)) : nil
            WatchSyncService.shared.sendMetricUpdate(
                workoutId: wid,
                currentDistance: self.distance,
                currentDuration: self.elapsedTime,
                currentPace: pace,
                liveHeartRate: self.heartRate > 0 ? self.heartRate : nil,
                caloriesBurned: self.activeEnergy > 0 ? self.activeEnergy : nil
            )
        }
    }
    
    /// Pause the current workout
    public func pauseWorkout() async {
        guard isActive, !isPaused, let session = workoutSession else { return }
        
        isLoading = true
        
        session.pause()
        isPaused = true
        if let wid = workoutId {
            WatchSyncService.shared.sendPause(workoutId: wid)
        }
        // Stop all timers/queries while paused
        stopRealTimeDataCollection()
        pauseStartDate = Date()
        
        isLoading = false
    }
    
    /// Resume the current workout
    public func resumeWorkout() async {
        guard isActive, isPaused, let session = workoutSession else { return }
        
        isLoading = true
        
        session.resume()
        isPaused = false
        if let wid = workoutId {
            WatchSyncService.shared.sendResume(workoutId: wid)
        }
        if let start = pauseStartDate {
            accumulatedPause += Date().timeIntervalSince(start)
            pauseStartDate = nil
        }
        // Restart timers/queries
        await startRealTimeDataCollection()
        
        isLoading = false
    }
    
    /// End the current workout
    public func endWorkout() async {
        guard isActive, let session = workoutSession, let builder = builder else { return }
        
        isLoading = true
        
        do {
            // Stop real-time data collection first
            stopRealTimeDataCollection()
            
            let endDate = Date()
            session.end()
            try await builder.endCollection(at: endDate)
            
            // Save the workout
            _ = try await builder.finishWorkout()
            
            // Compute summary metrics for sync
            let totalDuration = (self.startDate != nil) ? Date().timeIntervalSince(self.startDate!) : self.elapsedTime
            let totalDistance = self.distance
            let avgPace: Double? = totalDistance > 0 ? totalDuration / max(totalDistance / 1000.0, 0.001) : nil
            let avgHR: Double? = nil
            let calories: Double? = nil
            if let wid = workoutId {
                WatchSyncService.shared.sendStopConfirmed(
                    workoutId: wid,
                    totalDistance: totalDistance,
                    totalDuration: totalDuration,
                    averagePace: avgPace,
                    averageHeartRate: avgHR,
                    caloriesBurned: calories
                )
            }

            // Reset state
            self.workoutSession = nil
            self.builder = nil
            self.currentActivity = nil
            self.startDate = nil
            self.workoutId = nil
            if let obs = self.snapshotObserver { NotificationCenter.default.removeObserver(obs) }
            self.snapshotObserver = nil
            self.isActive = false
            self.isPaused = false
            self.elapsedTime = 0
            self.heartRate = 0
            self.activeEnergy = 0
            self.distance = 0
            
        } catch {
            errorMessage = "Workout konnte nicht beendet werden: \(error.localizedDescription)"
        }
        
        isLoading = false
    }
    
    /// Update workout metrics (called by timer)
    public func updateMetrics() async {
        guard isActive else { return }
        
        // Update elapsed time
        if let startDate = startDate {
            let base = Date().timeIntervalSince(startDate)
            elapsedTime = max(0, base - accumulatedPause)
        }
        
        // Real metrics are updated via HealthKit queries
        // This method just ensures elapsed time is current
    }
    
    // MARK: - Private HealthKit Real-Time Data Collection
    
    private func startRealTimeDataCollection() async {
        // Start timer for elapsed time updates
        await MainActor.run {
            metricsUpdateTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
                Task { @MainActor in
                    await self.updateMetrics()
                    if let wid = self.workoutId {
                        // Erwartet von iOS: Pace in Sekunden pro Meter (s/m)
                        let pace = (self.distance > 0 && self.elapsedTime > 0) ? (self.elapsedTime / max(self.distance, 0.001)) : nil
                        WatchSyncService.shared.sendMetricUpdate(
                            workoutId: wid,
                            currentDistance: self.distance,
                            currentDuration: self.elapsedTime,
                            currentPace: pace,
                            liveHeartRate: self.heartRate > 0 ? self.heartRate : nil,
                            caloriesBurned: self.activeEnergy > 0 ? self.activeEnergy : nil
                        )
                    }
                }
            }
        }
        
        // Start real-time HealthKit queries
        startHeartRateQuery()
        startDistanceQuery()
        startActiveEnergyQuery()
    }
    
    private func stopRealTimeDataCollection() {
        // Stop timer
        metricsUpdateTimer?.invalidate()
        metricsUpdateTimer = nil
        
        // Stop HealthKit queries
        if let query = heartRateQuery {
            healthStore.stop(query)
            heartRateQuery = nil
        }
        
        if let query = distanceQuery {
            healthStore.stop(query)
            distanceQuery = nil
        }
        
        if let query = activeEnergyQuery {
            healthStore.stop(query)
            activeEnergyQuery = nil
        }
    }
    
    private func startHeartRateQuery() {
        guard let heartRateType = HKQuantityType.quantityType(forIdentifier: .heartRate) else { return }
        
        // Only get samples from the current workout session
        let workoutPredicate = HKQuery.predicateForSamples(withStart: startDate, end: nil, options: .strictStartDate)
        
        let query = HKAnchoredObjectQuery(
            type: heartRateType,
            predicate: workoutPredicate,
            anchor: nil,
            limit: HKObjectQueryNoLimit
        ) { [weak self] _, samples, _, _, _ in
            Task { @MainActor in
                self?.processHeartRateSamples(samples)
            }
        }
        
        query.updateHandler = { [weak self] _, samples, _, _, _ in
            Task { @MainActor in
                self?.processHeartRateSamples(samples)
            }
        }
        
        heartRateQuery = query
        healthStore.execute(query)
    }
    
    private func startDistanceQuery() {
        guard let distanceType = distanceQuantityType() else {
            distance = 0
            distanceAnchor = nil
            return
        }

        let workoutPredicate = HKQuery.predicateForSamples(withStart: startDate, end: nil, options: .strictStartDate)

        distanceAnchor = nil
        distance = 0

        let query = HKAnchoredObjectQuery(
            type: distanceType,
            predicate: workoutPredicate,
            anchor: distanceAnchor,
            limit: HKObjectQueryNoLimit
        ) { [weak self] _, samples, _, newAnchor, _ in
            Task { @MainActor in
                guard let self else { return }
                self.distanceAnchor = newAnchor
                self.updateDistance(with: samples, reset: true, type: distanceType)
            }
        }

        query.updateHandler = { [weak self] _, samples, _, newAnchor, _ in
            Task { @MainActor in
                guard let self else { return }
                self.distanceAnchor = newAnchor
                self.updateDistance(with: samples, reset: false, type: distanceType)
            }
        }

        distanceQuery = query
        healthStore.execute(query)
    }
    
    private func startActiveEnergyQuery() {
        guard let energyType = HKQuantityType.quantityType(forIdentifier: .activeEnergyBurned) else { return }
        
        let workoutPredicate = HKQuery.predicateForSamples(withStart: startDate, end: nil, options: .strictStartDate)
        
        let query = HKAnchoredObjectQuery(
            type: energyType,
            predicate: workoutPredicate,
            anchor: nil,
            limit: HKObjectQueryNoLimit
        ) { [weak self] _, samples, _, _, _ in
            Task { @MainActor in
                self?.processActiveEnergySamples(samples)
            }
        }
        
        query.updateHandler = { [weak self] _, samples, _, _, _ in
            Task { @MainActor in
                self?.processActiveEnergySamples(samples)
            }
        }
        
        activeEnergyQuery = query
        healthStore.execute(query)
    }
    
    private func processHeartRateSamples(_ samples: [HKSample]?) {
        guard let samples = samples as? [HKQuantitySample], 
              let lastSample = samples.last else { return }
        
        let heartRateUnit = HKUnit.count().unitDivided(by: HKUnit.minute())
        let newHeartRate = lastSample.quantity.doubleValue(for: heartRateUnit)
        
        self.heartRate = newHeartRate
    }
    
    private func updateDistance(with samples: [HKSample]?, reset: Bool, type: HKQuantityType) {
        let meterUnit = HKUnit.meter()
        let quantitySamples = samples as? [HKQuantitySample] ?? []
        let increment = quantitySamples.reduce(0.0) { total, sample in
            total + sample.quantity.doubleValue(for: meterUnit)
        }

        if reset {
            if increment > 0 {
                distance = increment
            } else if let sumQuantity = builder?.statistics(for: type)?.sumQuantity() {
                distance = sumQuantity.doubleValue(for: meterUnit)
            } else {
                distance = 0
            }
        } else if increment > 0 {
            distance += increment
        }
    }

    private func distanceQuantityType() -> HKQuantityType? {
        guard let activity = currentActivity else {
            return HKQuantityType.quantityType(forIdentifier: .distanceWalkingRunning)
        }

        switch activity {
        case .cycling:
            return HKQuantityType.quantityType(forIdentifier: .distanceCycling)
        case .running, .walking, .hiking:
            return HKQuantityType.quantityType(forIdentifier: .distanceWalkingRunning)
        default:
            return HKQuantityType.quantityType(forIdentifier: .distanceWalkingRunning)
        }
    }
    
    private func processActiveEnergySamples(_ samples: [HKSample]?) {
        guard let samples = samples as? [HKQuantitySample] else { return }
        
        let calorieUnit = HKUnit.kilocalorie()
        let totalEnergy = samples.reduce(0.0) { total, sample in
            total + sample.quantity.doubleValue(for: calorieUnit)
        }
        
        self.activeEnergy = totalEnergy
    }
}
