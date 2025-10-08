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
#if os(iOS)
import CoreLocation
#endif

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
#if os(iOS)
    private let locationService = LocationTrackingService.shared
#endif
    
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
            session.liveHeartRate = 0
            session.caloriesBurned = 0
            
            let syncState = SyncState(context: context)
            syncState.id = UUID()
            session.syncState = syncState
            syncState.watchStatus = currentDevice == .watch ?
                WatchSyncStatus.synced.rawValue : WatchSyncStatus.connecting.rawValue
            syncState.phoneStatus = currentDevice == .phone ?
                PhoneSyncStatus.synced.rawValue : PhoneSyncStatus.inactive.rawValue
            syncState.lastSyncDate = Date()
            syncState.pendingActionsList = []
            
            try context.save()
            print("[Workout] session created id=\(session.id!.uuidString) act=\(activityType.rawValue)")
            
            try await startHealthKitWorkout(for: session)
            print("[Workout] healthkit workout started")
            
            session.status = WorkoutStatus.active.rawValue
            try context.save()
            
            self.currentSession = session
            self.deviceRole = .primary
            
            startLiveUpdates()
            
            // Update Watch Application Context
            WorkoutSyncService.shared.updateWatchApplicationContext(for: session)
#if os(iOS)
            if currentDevice == .phone {
                let isOutdoor = configureLocationService(for: session)
                HealthKitAuthorizationService.shared.setBackgroundLocationUpdatesEnabled(isOutdoor)
                if isOutdoor {
                    print("[Workout] enable location service (outdoor)")
                    locationService.start()
                } else {
                    locationService.stop()
                }
            }
#endif
            
            let syncEvent = SyncEvent.start(
                sourceDevice: currentDevice,
                workoutId: session.id!,
                activityType: activityType
            )
            await handleSyncEvent(syncEvent)
            await WorkoutSyncService.shared.sendSyncEvent(syncEvent)
            
            // Log workout start (privacy-safe)
            logger.logWorkoutStarted(
                activityType: activityType.rawValue,
                device: currentDevice.rawValue
            )
            
            sessionUpdatesSubject.send(.sessionStarted(session))
            print("[Workout] session started | id=\(session.id!.uuidString)")
            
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
            session.status = WorkoutStatus.paused.rawValue
            session.lastControlDevice = currentDevice.rawValue
            try context.save()
            
            let syncEvent = SyncEvent.pause(
                sourceDevice: currentDevice,
                workoutId: session.id!
            )
            await handleSyncEvent(syncEvent)
            await WorkoutSyncService.shared.sendSyncEvent(syncEvent)
            
            // Update Watch Application Context
            WorkoutSyncService.shared.updateWatchApplicationContext(for: session)
            
            stopLiveUpdates()
#if os(iOS)
            if currentDevice == .phone {
                locationService.pause()
            }
#endif
            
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
            session.status = WorkoutStatus.active.rawValue
            session.lastControlDevice = currentDevice.rawValue
            try context.save()
            
            let syncEvent = SyncEvent.resume(
                sourceDevice: currentDevice,
                workoutId: session.id!
            )
            await handleSyncEvent(syncEvent)
            await WorkoutSyncService.shared.sendSyncEvent(syncEvent)
            
            // Update Watch Application Context
            WorkoutSyncService.shared.updateWatchApplicationContext(for: session)
            
            startLiveUpdates()
#if os(iOS)
            if currentDevice == .phone {
                let isOutdoor = configureLocationService(for: session)
                HealthKitAuthorizationService.shared.setBackgroundLocationUpdatesEnabled(isOutdoor)
                if isOutdoor {
                    print("[Workout] resume -> resume location service")
                    locationService.resume()
                } else {
                    locationService.stop()
                }
            }
#endif
            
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
        await WorkoutSyncService.shared.sendSyncEvent(syncEvent)
        
        // Update sync state with pending action
        if let syncState = session.syncState {
            var pendingActions = syncState.pendingActionsList
            let stopAction = PendingAction(
                type: .stopRequest,
                sourceDevice: currentDevice,
                payload: nil
            )
            if !pendingActions.contains(where: { $0.type == .stopRequest && $0.sourceDevice == currentDevice }) {
                pendingActions.append(stopAction)
                syncState.pendingActionsList = pendingActions
                try? context.save()
            }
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
            
            session.totalDistance = finalMetrics.totalDistance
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
            
            let syncEvent = SyncEvent.stopConfirmed(
                sourceDevice: currentDevice,
                workoutId: session.id!,
                finalMetrics: finalMetrics
            )
            await handleSyncEvent(syncEvent)
            await WorkoutSyncService.shared.sendSyncEvent(syncEvent)
            
            // Update Watch Application Context (inactive)
            WorkoutSyncService.shared.updateWatchApplicationContext(for: session)
            
            stopLiveUpdates()
#if os(iOS)
            if currentDevice == .phone {
                locationService.stop()
                HealthKitAuthorizationService.shared.setBackgroundLocationUpdatesEnabled(false)
            }
#endif
            clearPendingActions(for: session)
            
            let completedSession = session
            self.currentSession = nil
            self.deviceRole = .secondary
            self.activeWorkout = nil
            self.workoutBuilder = nil
            
            logger.logWorkoutCompleted(
                activityType: completedSession.activityTypeEnum.rawValue,
                device: currentDevice.rawValue,
                duration: completedSession.totalDuration
            )
            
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
        case .kilometerSegment:
            await handleKilometerSegmentEvent(event)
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
#if os(iOS)
                    if currentDevice == .phone {
                        let isOutdoor = configureLocationService(for: session)
                        HealthKitAuthorizationService.shared.setBackgroundLocationUpdatesEnabled(isOutdoor)
                        if isOutdoor {
                            print("[Workout] restore -> start location service (outdoor)")
                            locationService.start()
                        } else {
                            locationService.stop()
                        }
                    }
#endif
                }
            }
        } catch {
            logger.logError(error, context: "restore_active_session", category: .workout)
        }
    }
    
    private func startHealthKitWorkout(for session: WorkoutSession) async throws {
        let activityType = WorkoutActivityType(rawValue: session.activityType!) ?? .running
        let configuration = HKWorkoutConfiguration()
        configuration.activityType = activityType.hkWorkoutActivityType
        configuration.locationType = activityType.defaultLocationType
        
        let builder = HKWorkoutBuilder(healthStore: healthStore, configuration: configuration, device: .local())
        try await builder.beginCollection(at: session.startDate ?? Date())
        self.workoutBuilder = builder
        
#if os(iOS)
        if currentDevice == .phone, activityType.defaultLocationType == .outdoor {
            HealthKitAuthorizationService.shared.setBackgroundLocationUpdatesEnabled(true)
            await reattachLocationServiceIfNeeded(for: session)
        } else if currentDevice == .phone {
            HealthKitAuthorizationService.shared.setBackgroundLocationUpdatesEnabled(false)
        }
#endif
    }
    
    private func finalizeHealthKitWorkout(for session: WorkoutSession) async throws -> WorkoutSummaryMetrics {
        guard let builder = workoutBuilder else {
            print("[Workout] finalize: no builder -> fallback metrics")
            let endDate = Date()
            let totalDuration = endDate.timeIntervalSince(session.startDate ?? endDate)
            let totalDistance = session.totalDistance
            let averagePace = totalDuration > 0 && totalDistance > 0 ? totalDuration / totalDistance : nil
            return WorkoutSummaryMetrics(
                totalDistance: totalDistance,
                totalDuration: totalDuration,
                averagePace: averagePace,
                averageHeartRate: session.averageHeartRate.clamped(to: 40...220),
                caloriesBurned: session.caloriesBurned > 0 ? session.caloriesBurned : nil,
                segmentCount: session.metrics?.count ?? 0
            )
        }
        
        let endDate = Date()
        try await builder.endCollection(at: endDate)
        let workout = try await builder.finishWorkout()
        self.activeWorkout = workout
        
        let totalDuration = endDate.timeIntervalSince(session.startDate ?? endDate)
        let totalDistance = session.totalDistance
        let averagePace = totalDuration > 0 && totalDistance > 0 ? totalDuration / totalDistance : nil
        
        return WorkoutSummaryMetrics(
            totalDistance: totalDistance,
            totalDuration: totalDuration,
            averagePace: averagePace,
            averageHeartRate: session.averageHeartRate.clamped(to: 40...220),
            caloriesBurned: session.caloriesBurned > 0 ? session.caloriesBurned : nil,
            segmentCount: session.metrics?.count ?? 0
        )
    }
    
    private func cancelSession(session: WorkoutSession) async throws {
        session.status = WorkoutStatus.cancelled.rawValue
        session.endDate = Date()
        try context.save()
        
        if let builder = workoutBuilder {
            builder.discardWorkout()
        }
        
        stopLiveUpdates()
#if os(iOS)
        if currentDevice == .phone {
            locationService.stop()
            HealthKitAuthorizationService.shared.setBackgroundLocationUpdatesEnabled(false)
        }
#endif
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
        let duration = session.totalDuration > 0 && session.statusEnum != .active ? session.totalDuration : currentTime.timeIntervalSince(session.startDate ?? currentTime)
        let distance = session.totalDistance
        
        let liveMetrics = LiveWorkoutMetrics(
            currentDistance: distance,
            currentDuration: duration,
            currentPace: (distance > 0 && duration > 0) ? duration / distance : nil,
            liveHeartRate: session.liveHeartRate > 0 ? session.liveHeartRate : nil,
            caloriesBurned: session.caloriesBurned > 0 ? session.caloriesBurned : nil
        )
        
        session.totalDuration = duration
        try? context.save()
        
        let paceStr = liveMetrics.currentPace.map { String(format: "%.2f min/km", ($0 * 1000) / 60) } ?? "--"
        print("[Workout] live d=\(String(format: "%.3f", distance / 1000))km t=\(Int(duration))s pace=\(paceStr)")
        
        let syncEvent = SyncEvent.metricUpdate(
            sourceDevice: currentDevice,
            workoutId: session.id!,
            metrics: liveMetrics
        )
        await handleSyncEvent(syncEvent)
        sessionUpdatesSubject.send(.metricsUpdated(session, liveMetrics))
    }
    
    private func clearPendingActions(for session: WorkoutSession) {
        if let syncState = session.syncState {
            syncState.clearAllPendingActions()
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
            } else {
                await createSessionFromStartEvent(event)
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
#if os(iOS)
                if currentDevice == .phone {
                    locationService.pause()
                }
#endif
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
#if os(iOS)
                if currentDevice == .phone {
                    let isOutdoor = configureLocationService(for: session)
                    HealthKitAuthorizationService.shared.setBackgroundLocationUpdatesEnabled(isOutdoor)
                    if isOutdoor { locationService.resume() } else { locationService.stop() }
                }
#endif
                sessionUpdatesSubject.send(.sessionResumed(session))
            }
        }
    }
    
    private func handleStopRequestEvent(_ event: SyncEvent) async {
        guard let session = findSession(by: event.workoutId) else { return }
        
        // Actually stop the workout when stop request is received from Watch
        do {
            try await confirmStop()
        } catch {
            errorSubject.send(.healthKitError(error))
        }
    }
    
    private func handleStopConfirmEvent(_ event: SyncEvent) async {
        guard let session = findSession(by: event.workoutId) else {
            if let session = await createSessionFromStopEvent(event) {
                currentSession = session
            }
            return
        }
        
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
    
    private func handleKilometerSegmentEvent(_ event: SyncEvent) async {
        guard let session = findSession(by: event.workoutId),
              let payload = event.payload,
              case .kilometerSegment(let segmentData) = payload else { return }
        
        // Persist segment in Core Data
        let segment = WorkoutSegment(context: context)
        segment.workoutId = event.workoutId
        segment.segmentIndex = Int32(segmentData.segmentIndex)
        segment.startDate = segmentData.startDate
        segment.endDate = segmentData.endDate
        segment.duration = segmentData.duration
        segment.distance = segmentData.distance
        segment.avgPace = segmentData.avgPace
        segment.avgHeartRate = segmentData.avgHeartRate
        segment.avgSpeed = segmentData.distance / segmentData.duration
        segment.calories = 0 // Will be calculated later if needed
        segment.cadence = 0 // Not available from watch data
        
        do {
            try context.save()
            logger.logGeneralEvent("✅ Kilometer segment persisted", context: "kilometer_segment_persist")
        } catch {
            logger.logError(error, context: "persist_kilometer_segment", category: .persistence)
        }
    }
    
    private func handleSyncAckEvent(_ event: SyncEvent) async {
        guard case .syncAck(let acknowledgedEventId) = event.payload else { return }
        guard let session = findSession(by: event.workoutId), let syncState = session.syncState else { return }
        syncState.removeAcknowledgement(for: acknowledgedEventId)
        try? context.save()
    }
    
#if os(iOS)
    @discardableResult
    private func configureLocationService(for session: WorkoutSession) -> Bool {
        let activity = WorkoutActivityType(rawValue: session.activityType ?? "") ?? .running
        guard activity.defaultLocationType == .outdoor else {
            locationService.onDistanceDelta = nil
            return false
        }
        locationService.onDistanceDelta = { [weak self] delta in
            guard let self = self, let session = self.currentSession else { return }
            session.totalDistance += delta
            try? self.context.save()
            print("[Workout] distance += \(Int(delta))m -> total=\(String(format: "%.2f", session.totalDistance/1000))km")
        }
        return true
    }

    private func reattachLocationServiceIfNeeded(for session: WorkoutSession) async {
        let isOutdoor = configureLocationService(for: session)
        if isOutdoor {
            locationService.start()
        } else {
            locationService.stop()
        }
    }
#endif
    
    private func createSessionFromStartEvent(_ event: SyncEvent) async {
        guard case .start(let activityType) = event.payload else { return }
        if findSession(by: event.workoutId) != nil { return }

        let session = WorkoutSession(context: context)
        session.id = event.workoutId
        session.activityType = activityType.rawValue
        session.startDate = event.timestamp
        session.status = WorkoutStatus.active.rawValue
        session.originDevice = event.sourceDevice.rawValue
        session.lastControlDevice = event.sourceDevice.rawValue
        session.totalDistance = 0
        session.totalDuration = 0

        let syncState = SyncState(context: context)
        syncState.id = UUID()
        syncState.watchStatus = event.sourceDevice == .watch ? WatchSyncStatus.synced.rawValue : WatchSyncStatus.connecting.rawValue
        syncState.phoneStatus = event.sourceDevice == .phone ? PhoneSyncStatus.synced.rawValue : PhoneSyncStatus.inactive.rawValue
        syncState.lastSyncDate = Date()
        session.syncState = syncState

        do {
            try context.save()
            currentSession = session
            sessionUpdatesSubject.send(.sessionStarted(session))
        } catch {
            logger.logError(error, context: "create_session_from_start_event", category: .workout)
            context.delete(session)
        }
    }

    private func createSessionFromStopEvent(_ event: SyncEvent) async -> WorkoutSession? {
        guard case .stopConfirmed(let metrics) = event.payload else { return nil }
        if let existing = findSession(by: event.workoutId) { return existing }

        let session = WorkoutSession(context: context)
        session.id = event.workoutId
        let inferredActivity: WorkoutActivityType
        if let current = currentSession {
            inferredActivity = current.activityTypeEnum
        } else if let session = findSession(by: event.workoutId) {
            inferredActivity = session.activityTypeEnum
        } else if metrics.totalDistance > 0 {
            inferredActivity = .running
        } else {
            inferredActivity = .running
        }
        session.activityType = inferredActivity.rawValue
        session.startDate = event.timestamp.addingTimeInterval(-metrics.totalDuration)
        session.endDate = event.timestamp
        session.status = WorkoutStatus.completed.rawValue
        session.originDevice = event.sourceDevice.rawValue
        session.lastControlDevice = event.sourceDevice.rawValue
        session.totalDistance = metrics.totalDistance
        session.totalDuration = metrics.totalDuration
        session.averagePace = metrics.averagePace ?? 0
        session.averageHeartRate = metrics.averageHeartRate ?? 0
        session.caloriesBurned = metrics.caloriesBurned ?? 0

        let syncState = SyncState(context: context)
        syncState.id = UUID()
        syncState.watchStatus = WatchSyncStatus.synced.rawValue
        syncState.phoneStatus = PhoneSyncStatus.synced.rawValue
        syncState.lastSyncDate = Date()
        session.syncState = syncState

        do {
            try context.save()
            sessionUpdatesSubject.send(.sessionCompleted(session))
            return session
        } catch {
            logger.logError(error, context: "create_session_from_stop_event", category: .workout)
            context.delete(session)
            return nil
        }
    }
}

extension WorkoutCoordinator {
    /// Erstellt eine minimale lokale Session anhand eines Context-Hints (ohne HealthKit-Start),
    /// damit die iOS-App eine auf der Watch gestartete Aktivität sofort anzeigen kann.
    public func createSessionShellFromContext(workoutId: UUID, activityRaw: String?, source: DeviceType) async {
        if let _ = findSession(by: workoutId) { return }

        let activity = WorkoutActivityType(rawValue: activityRaw ?? "") ?? .running

        let session = WorkoutSession(context: context)
        session.id = workoutId
        session.activityType = activity.rawValue
        session.startDate = Date()
        session.status = WorkoutStatus.active.rawValue
        session.originDevice = source.rawValue
        session.lastControlDevice = source.rawValue
        session.totalDistance = 0
        session.totalDuration = 0

        let syncState = SyncState(context: context)
        syncState.id = UUID()
        syncState.watchStatus = source == .watch ? WatchSyncStatus.synced.rawValue : WatchSyncStatus.connecting.rawValue
        syncState.phoneStatus = source == .phone ? PhoneSyncStatus.synced.rawValue : PhoneSyncStatus.inactive.rawValue
        syncState.lastSyncDate = Date()
        session.syncState = syncState

        do {
            try context.save()
            self.currentSession = session
            self.deviceRole = .secondary
            sessionUpdatesSubject.send(.sessionStarted(session))
        } catch {
            logger.logError(error, context: "create_session_shell_from_context", category: .workout)
            context.delete(session)
        }
    }
}

private extension Double {
    func clamped(to range: ClosedRange<Double>) -> Double {
        if self.isNaN { return range.lowerBound }
        return max(range.lowerBound, min(range.upperBound, self))
    }
}