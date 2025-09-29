//
//  WorkoutCoordinator.swift
//  LiftVolt
//
//  Created by LiftVolt Agent on 2025-09-29.
//

import Foundation
import HealthKit
import CoreData
import Observation
import Combine

@Observable
@MainActor
public final class WorkoutCoordinator {
    // MARK: - Singleton
    public static let shared = WorkoutCoordinator()
    
    // MARK: - Dependencies
    private let healthStore = HKHealthStore()
    private let context: NSManagedObjectContext
    private let authService = HealthKitAuthorizationService.shared
    private let logger = PrivacyLogger.shared
    
    // MARK: - Properties
    public private(set) var currentSession: WorkoutSession?
    public private(set) var isStarting: Bool = false
    public private(set) var lastError: Error?
    public private(set) var deviceRole: DeviceRole = .secondary
    
    // Current device type
    #if os(watchOS)
    private let currentDevice: DeviceType = .watch
    #else
    private let currentDevice: DeviceType = .phone
    #endif
    
    // MARK: - Publishers
    private let sessionUpdatesSubject = PassthroughSubject<WorkoutSessionUpdate, Never>()
    public var sessionUpdates: AnyPublisher<WorkoutSessionUpdate, Never> {
        sessionUpdatesSubject.eraseToAnyPublisher()
    }
    
    private let errorSubject = PassthroughSubject<WorkoutCoordinatorError, Never>()
    public var errors: AnyPublisher<WorkoutCoordinatorError, Never> {
        errorSubject.eraseToAnyPublisher()
    }
    
    // MARK: - Timer for live updates
    private var liveUpdateTimer: Timer?
    private var activeWorkout: HKWorkout?
    private var workoutBuilder: HKWorkoutBuilder?
    
    // MARK: - Types
    public enum DeviceRole {
        case primary   // Device that controls the workout
        case secondary // Device that receives updates
    }
    
    public enum WorkoutSessionUpdate {
        case sessionStarted(WorkoutSession)
        case sessionPaused(WorkoutSession)
        case sessionResumed(WorkoutSession)
        case sessionCompleted(WorkoutSession)
        case sessionCancelled(WorkoutSession)
        case metricsUpdated(WorkoutSession, LiveWorkoutMetrics)
        case syncEventReceived(SyncEvent)
    }
    
    public enum WorkoutCoordinatorError: LocalizedError {
        case noActiveSession
        case invalidTransition(from: WorkoutStatus, to: WorkoutStatus)
        case authorizationRequired
        case healthKitError(Error)
        case persistenceError(Error)
        case deviceConflict(message: String)
        case invalidPayload
        
        public var errorDescription: String? {
            switch self {
            case .noActiveSession:
                return "Keine aktive Workout-Session vorhanden"
            case .invalidTransition(let from, let to):
                return "Ungültiger Statuswechsel von \(from.rawValue) zu \(to.rawValue)"
            case .authorizationRequired:
                return "HealthKit-Berechtigung erforderlich"
            case .healthKitError(let error):
                return "HealthKit-Fehler: \(error.localizedDescription)"
            case .persistenceError(let error):
                return "Speicherfehler: \(error.localizedDescription)"
            case .deviceConflict(let message):
                return "Gerätekonflikt: \(message)"
            case .invalidPayload:
                return "Ungültige Payload in SyncEvent"
            }
        }
    }
    
    // MARK: - Initialization
    private init() {
        self.context = PersistenceController.shared.container.viewContext
        
        // Check for existing active session on startup
        restoreActiveSession()
    }
    
    // MARK: - Public API
    
    /// Startet eine neue Workout-Session
    public func startSession(activityType: WorkoutActivityType) async throws {
        guard currentSession == nil else {
            throw WorkoutCoordinatorError.noActiveSession
        }
        
        // Prüfe Berechtigungen
        guard await authService.checkAuthorizationStatus() else {
            throw WorkoutCoordinatorError.authorizationRequired
        }
        
        isStarting = true
        defer { isStarting = false }
        
        do {
            // Erstelle WorkoutSession Entity
            let session = WorkoutSession(context: context)
            session.id = UUID()
            session.activityType = activityType.rawValue
            session.startDate = Date()
            session.status = WorkoutStatus.planned.rawValue
            session.originDevice = currentDevice.rawValue
            session.lastControlDevice = currentDevice.rawValue
            session.totalDistance = 0.0
            session.totalDuration = 0.0
            
            // Erstelle SyncState
            let syncState = SyncState(context: context)
            syncState.id = UUID()
            session.syncState = syncState
            syncState.watchStatus = currentDevice == .watch ? 
                WatchSyncStatus.synced.rawValue : WatchSyncStatus.connecting.rawValue
            syncState.phoneStatus = currentDevice == .phone ? 
                PhoneSyncStatus.synced.rawValue : PhoneSyncStatus.inactive.rawValue
            syncState.lastSyncDate = Date()
            syncState.pendingActionsList = []
            
            session.syncState = syncState
            
            // Speichere in Core Data
            try context.save()
            
            // Starte HealthKit Workout
            try await startHealthKitWorkout(for: session)
            
            // Update Session Status
            session.status = WorkoutStatus.active.rawValue
            try context.save()
            
            // Set as current session
            self.currentSession = session
            self.deviceRole = .primary
            
            // Start live updates
            startLiveUpdates()
            
            // Create and send sync event
            let syncEvent = SyncEvent.start(
                sourceDevice: currentDevice,
                workoutId: session.id!,
                activityType: activityType
            )
            await handleSyncEvent(syncEvent)
            
            // Log workout start (privacy-safe)
            logger.logWorkoutStarted(
                activityType: activityType.rawValue,
                device: currentDevice.rawValue
            )
            
            // Notify observers
            sessionUpdatesSubject.send(.sessionStarted(session))
            
        } catch {
            self.lastError = error
            if let session = currentSession {
                try? await cancelSession(session: session)
            }
            throw WorkoutCoordinatorError.healthKitError(error)
        }
    }
    
    /// Pausiert die aktuelle Session
    public func pauseSession() async throws {
        guard let session = currentSession else {
            throw WorkoutCoordinatorError.noActiveSession
        }
        
        guard session.statusEnum == .active else {
            throw WorkoutCoordinatorError.invalidTransition(
                from: session.statusEnum,
                to: .paused
            )
        }
        
        do {
            // Pausiere HealthKit Workout
            if let builder = workoutBuilder {
                // Note: HKWorkoutBuilder does not have pauseWorkout method
                // The pause is handled by status tracking only
            }
            
            // Update Session
            session.status = WorkoutStatus.paused.rawValue
            session.lastControlDevice = currentDevice.rawValue
            try context.save()
            
            // Create sync event
            let syncEvent = SyncEvent.pause(
                sourceDevice: currentDevice,
                workoutId: session.id!
            )
            await handleSyncEvent(syncEvent)
            
            // Stop live updates temporarily
            stopLiveUpdates()
            
            // Notify observers
            sessionUpdatesSubject.send(.sessionPaused(session))
            
        } catch {
            self.lastError = error
            throw WorkoutCoordinatorError.healthKitError(error)
        }
    }
    
    /// Setzt eine pausierte Session fort
    public func resumeSession() async throws {
        guard let session = currentSession else {
            throw WorkoutCoordinatorError.noActiveSession
        }
        
        guard session.statusEnum == .paused else {
            throw WorkoutCoordinatorError.invalidTransition(
                from: session.statusEnum,
                to: .active
            )
        }
        
        do {
            // Resume HealthKit Workout
            if let builder = workoutBuilder {
                // Note: HKWorkoutBuilder does not have resumeWorkout method
                // The resume is handled by status tracking only
            }
            
            // Update Session
            session.status = WorkoutStatus.active.rawValue
            session.lastControlDevice = currentDevice.rawValue
            try context.save()
            
            // Create sync event
            let syncEvent = SyncEvent.resume(
                sourceDevice: currentDevice,
                workoutId: session.id!
            )
            await handleSyncEvent(syncEvent)
            
            // Restart live updates
            startLiveUpdates()
            
            // Notify observers
            sessionUpdatesSubject.send(.sessionResumed(session))
            
        } catch {
            self.lastError = error
            throw WorkoutCoordinatorError.healthKitError(error)
        }
    }
    
    /// Fordert das Beenden der Session an
    public func requestStop() async throws {
        guard let session = currentSession else {
            throw WorkoutCoordinatorError.noActiveSession
        }
        
        guard session.statusEnum == .active || session.statusEnum == .paused else {
            throw WorkoutCoordinatorError.invalidTransition(
                from: session.statusEnum,
                to: .completed
            )
        }
        
        // Create stop request event
        let syncEvent = SyncEvent.stopRequested(
            sourceDevice: currentDevice,
            workoutId: session.id!
        )
        await handleSyncEvent(syncEvent)
        
        // Update sync state with pending action
        if let syncState = session.syncState {
            var pendingActions = syncState.pendingActionsList
            let stopAction = PendingAction(
                type: .stopRequest,
                sourceDevice: currentDevice,
                payload: nil
            )
            pendingActions.append(stopAction)
            syncState.pendingActionsList = pendingActions
            try context.save()
        }
    }
    
    /// Bestätigt das Beenden der Session
    public func confirmStop() async throws {
        guard let session = currentSession else {
            throw WorkoutCoordinatorError.noActiveSession
        }
        
        // Check device rules: if started on watch, only watch can confirm stop
        if session.originDeviceEnum == .watch && currentDevice != .watch {
            throw WorkoutCoordinatorError.deviceConflict(
                message: "Workout wurde auf der Apple Watch gestartet und muss dort beendet werden"
            )
        }
        
        do {
            // Finalize HealthKit Workout
            let finalMetrics = try await finalizeHealthKitWorkout(for: session)
            
            // Update Session with final data
            session.status = WorkoutStatus.completed.rawValue
            session.endDate = Date()
            session.totalDuration = session.endDate!.timeIntervalSince(session.startDate!)
            session.lastControlDevice = currentDevice.rawValue
            
            // Save final metrics to session
            if let avgPace = finalMetrics.averagePace {
                session.averagePace = avgPace
            }
            if let avgHR = finalMetrics.averageHeartRate {
                session.averageHeartRate = avgHR
            }
            if let calories = finalMetrics.caloriesBurned {
                session.caloriesBurned = calories
            }
            
            try context.save()
            
            // Create stop confirmed event
            let syncEvent = SyncEvent.stopConfirmed(
                sourceDevice: currentDevice,
                workoutId: session.id!,
                finalMetrics: finalMetrics
            )
            await handleSyncEvent(syncEvent)
            
            // Clean up
            stopLiveUpdates()
            clearPendingActions(for: session)
            
            // Reset current session
            let completedSession = session
            self.currentSession = nil
            self.deviceRole = .secondary
            self.activeWorkout = nil
            self.workoutBuilder = nil
            
            // Log workout completion (privacy-safe)
            logger.logWorkoutCompleted(
                activityType: completedSession.activityTypeEnum.rawValue,
                device: currentDevice.rawValue,
                duration: completedSession.totalDuration
            )
            
            // Notify observers
            sessionUpdatesSubject.send(.sessionCompleted(completedSession))
            
        } catch {
            self.lastError = error
            throw WorkoutCoordinatorError.healthKitError(error)
        }
    }
    
    /// Verarbeitet eingehende SyncEvents von anderen Geräten
    public func handleSyncEvent(_ event: SyncEvent) async {
        guard event.isValid else {
            errorSubject.send(.invalidPayload)
            return
        }
        
        // Handle based on event type and device priority
        switch event.type {
        case .start:
            await handleStartEvent(event)
        case .pause:
            await handlePauseEvent(event)
        case .resume:
            await handleResumeEvent(event)
        case .stopRequested:
            await handleStopRequestEvent(event)
        case .stopConfirmed:
            await handleStopConfirmEvent(event)
        case .metricUpdate:
            await handleMetricUpdateEvent(event)
        case .statusUpdate:
            await handleStatusUpdateEvent(event)
        case .syncAck:
            await handleSyncAckEvent(event)
        }
        
        // Notify observers
        sessionUpdatesSubject.send(.syncEventReceived(event))
    }
    
    // MARK: - Private Methods
    
    private func restoreActiveSession() {
        let request: NSFetchRequest<WorkoutSession> = WorkoutSession.fetchRequest()
        request.predicate = NSPredicate(format: "status IN %@", [
            WorkoutStatus.active.rawValue,
            WorkoutStatus.paused.rawValue
        ])
        request.sortDescriptors = [NSSortDescriptor(keyPath: \WorkoutSession.startDate, ascending: false)]
        request.fetchLimit = 1
        
        do {
            let sessions = try context.fetch(request)
            if let session = sessions.first {
                self.currentSession = session
                self.deviceRole = session.lastControlDevice == currentDevice.rawValue ? .primary : .secondary
                
                if session.statusEnum == .active {
                    startLiveUpdates()
                }
            }
        } catch {
            logger.logError(error, context: "restore_active_session", category: .workout)
        }
    }
    
    private func startHealthKitWorkout(for session: WorkoutSession) async throws {
        let activityType = WorkoutActivityType(rawValue: session.activityType!)!
        let configuration = HKWorkoutConfiguration()
        configuration.activityType = activityType.hkWorkoutActivityType
        configuration.locationType = .outdoor
        
        let builder = HKWorkoutBuilder(healthStore: healthStore, configuration: configuration, device: .local())
        
        try await builder.beginCollection(at: session.startDate!)
        
        self.workoutBuilder = builder
        // session.healthKitIdentifier wird automatisch gesetzt wenn das Workout gestartet wird
    }
    
    private func finalizeHealthKitWorkout(for session: WorkoutSession) async throws -> WorkoutSummaryMetrics {
        guard let builder = workoutBuilder else {
            throw WorkoutCoordinatorError.healthKitError(
                NSError(domain: "WorkoutCoordinator", code: -1, userInfo: [NSLocalizedDescriptionKey: "No workout builder available"])
            )
        }
        
        let endDate = Date()
        try await builder.endCollection(at: endDate)
        
        let workout = try await builder.finishWorkout()
        self.activeWorkout = workout
        
        // Calculate final metrics
        let totalDuration = endDate.timeIntervalSince(session.startDate!)
        let totalDistance = session.totalDistance
        
        let averagePace = totalDuration > 0 && totalDistance > 0 ? totalDuration / totalDistance : nil
        
        return WorkoutSummaryMetrics(
            totalDistance: totalDistance,
            totalDuration: totalDuration,
            averagePace: averagePace,
            averageHeartRate: session.averageHeartRate,
            caloriesBurned: session.caloriesBurned,
            segmentCount: session.metrics?.count ?? 0
        )
    }
    
    private func cancelSession(session: WorkoutSession) async throws {
        session.status = WorkoutStatus.cancelled.rawValue
        session.endDate = Date()
        try context.save()
        
        if let builder = workoutBuilder {
            try await builder.discardWorkout()
        }
        
        stopLiveUpdates()
        clearPendingActions(for: session)
        
        self.currentSession = nil
        self.deviceRole = .secondary
        self.activeWorkout = nil
        self.workoutBuilder = nil
        
        sessionUpdatesSubject.send(.sessionCancelled(session))
    }
    
    private func startLiveUpdates() {
        liveUpdateTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                await self?.updateLiveMetrics()
            }
        }
    }
    
    private func stopLiveUpdates() {
        liveUpdateTimer?.invalidate()
        liveUpdateTimer = nil
    }
    
    private func updateLiveMetrics() async {
        guard let session = currentSession,
              session.statusEnum == .active else { return }
        
        let currentTime = Date()
        let duration = currentTime.timeIntervalSince(session.startDate!)
        
        let liveMetrics = LiveWorkoutMetrics(
            currentDistance: session.totalDistance,
            currentDuration: duration,
            currentPace: duration > 0 && session.totalDistance > 0 ? duration / session.totalDistance : nil,
            liveHeartRate: session.liveHeartRate,
            caloriesBurned: session.caloriesBurned
        )
        
        // Update session
        session.totalDuration = duration
        try? context.save()
        
        // Send metrics update event
        let syncEvent = SyncEvent.metricUpdate(
            sourceDevice: currentDevice,
            workoutId: session.id!,
            metrics: liveMetrics
        )
        await handleSyncEvent(syncEvent)
        
        // Notify observers
        sessionUpdatesSubject.send(.metricsUpdated(session, liveMetrics))
    }
    
    private func clearPendingActions(for session: WorkoutSession) {
        if let syncState = session.syncState {
            syncState.pendingActionsList = []
            try? context.save()
        }
    }
    
    private func findSession(by workoutId: UUID) -> WorkoutSession? {
        let request: NSFetchRequest<WorkoutSession> = WorkoutSession.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", workoutId as CVarArg)
        request.fetchLimit = 1
        
        do {
            let sessions = try context.fetch(request)
            return sessions.first
        } catch {
            logger.logError(error, context: "find_session_by_id", category: .persistence)
            return nil
        }
    }
    
    // MARK: - SyncEvent Handlers
    
    private func handleStartEvent(_ event: SyncEvent) async {
        if event.sourceDevice != currentDevice {
            self.deviceRole = .secondary
            if let session = findSession(by: event.workoutId) {
                self.currentSession = session
            }
        }
    }
    
    private func handlePauseEvent(_ event: SyncEvent) async {
        guard let session = findSession(by: event.workoutId) else { return }
        
        if event.sourceDevice == .watch || deviceRole == .secondary {
            session.status = WorkoutStatus.paused.rawValue
            session.lastControlDevice = event.sourceDevice.rawValue
            try? context.save()
            
            if session == currentSession {
                stopLiveUpdates()
                sessionUpdatesSubject.send(.sessionPaused(session))
            }
        }
    }
    
    private func handleResumeEvent(_ event: SyncEvent) async {
        guard let session = findSession(by: event.workoutId) else { return }
        
        if event.sourceDevice == .watch || deviceRole == .secondary {
            session.status = WorkoutStatus.active.rawValue
            session.lastControlDevice = event.sourceDevice.rawValue
            try? context.save()
            
            if session == currentSession {
                startLiveUpdates()
                sessionUpdatesSubject.send(.sessionResumed(session))
            }
        }
    }
    
    private func handleStopRequestEvent(_ event: SyncEvent) async {
        guard let session = findSession(by: event.workoutId) else { return }
        
        if let syncState = session.syncState {
            var pendingActions = syncState.pendingActionsList
            let stopAction = PendingAction(
                type: .stopRequest,
                sourceDevice: currentDevice,
                payload: nil
            )
            if !pendingActions.contains(where: { $0.type == .stopRequest }) {
                pendingActions.append(stopAction)
                syncState.pendingActionsList = pendingActions
                try? context.save()
            }
        }
    }
    
    private func handleStopConfirmEvent(_ event: SyncEvent) async {
        guard let session = findSession(by: event.workoutId) else { return }
        
        session.status = WorkoutStatus.completed.rawValue
        session.endDate = Date()
        session.lastControlDevice = event.sourceDevice.rawValue
        
        if let payload = event.payload,
           case .stopConfirmed(let metrics) = payload {
            session.totalDistance = metrics.totalDistance
            session.totalDuration = metrics.totalDuration
            if let avgPace = metrics.averagePace {
                session.averagePace = avgPace
            }
            if let avgHR = metrics.averageHeartRate {
                session.averageHeartRate = avgHR
            }
            if let calories = metrics.caloriesBurned {
                session.caloriesBurned = calories
            }
        }
        
        try? context.save()
        
        if session == currentSession {
            stopLiveUpdates()
            clearPendingActions(for: session)
            self.currentSession = nil
            self.deviceRole = .secondary
            sessionUpdatesSubject.send(.sessionCompleted(session))
        }
    }
    
    private func handleMetricUpdateEvent(_ event: SyncEvent) async {
        guard let session = findSession(by: event.workoutId),
              let payload = event.payload,
              case .metricUpdate(let metrics) = payload else { return }
        
        if event.sourceDevice == .watch || deviceRole == .secondary {
            session.totalDistance = metrics.currentDistance
            session.totalDuration = metrics.currentDuration
            session.liveHeartRate = metrics.liveHeartRate ?? 0
            session.caloriesBurned = metrics.caloriesBurned ?? 0
            try? context.save()
            
            if session == currentSession {
                sessionUpdatesSubject.send(.metricsUpdated(session, metrics))
            }
        }
    }
    
    private func handleStatusUpdateEvent(_ event: SyncEvent) async {
        guard let session = findSession(by: event.workoutId),
              let payload = event.payload,
              case .statusUpdate(let status) = payload else { return }
        
        if event.sourceDevice == .watch || deviceRole == .secondary {
            session.status = status.rawValue
            session.lastControlDevice = event.sourceDevice.rawValue
            try? context.save()
        }
    }
    
    private func handleSyncAckEvent(_ event: SyncEvent) async {
        // Handle acknowledgment of sync events
        // TODO: Remove acknowledged events from pending queue
    }
}