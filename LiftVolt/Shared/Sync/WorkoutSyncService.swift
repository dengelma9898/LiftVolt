//
//  WorkoutSyncService.swift
//  LiftVolt
//
//  Created by LiftVolt Agent on 2025-09-29.
//

import Foundation
import WatchConnectivity
import CoreData
import Observation
import Combine

@Observable
@MainActor
public final class WorkoutSyncService: NSObject {
    // MARK: - Singleton
    public static let shared = WorkoutSyncService()
    
    // MARK: - Dependencies
    private let context: NSManagedObjectContext
    private let workoutCoordinator = WorkoutCoordinator.shared
    private let logger = PrivacyLogger.shared
    
    // MARK: - Properties
    public private(set) var isSessionReachable: Bool = false
    public private(set) var isSessionActivated: Bool = false
    public private(set) var lastSyncDate: Date?
    public private(set) var pendingEvents: [SyncEvent] = []
    public private(set) var connectionStatus: ConnectionStatus = .disconnected
    public private(set) var isWatchConnectivitySupported: Bool
    public private(set) var isWatchPaired: Bool = false
    public private(set) var isWatchAppInstalled: Bool = false
    
    // Current device type
    #if os(watchOS)
    private let currentDevice: DeviceType = .watch
    #else
    private let currentDevice: DeviceType = .phone
    #endif
    
    // MARK: - Publishers
    private let connectionStatusSubject = PassthroughSubject<ConnectionStatus, Never>()
    public var connectionStatusUpdates: AnyPublisher<ConnectionStatus, Never> {
        connectionStatusSubject.eraseToAnyPublisher()
    }
    
    private let syncEventSubject = PassthroughSubject<SyncEvent, Never>()
    public var syncEventUpdates: AnyPublisher<SyncEvent, Never> {
        syncEventSubject.eraseToAnyPublisher()
    }
    
    private let errorSubject = PassthroughSubject<SyncError, Never>()
    public var errorUpdates: AnyPublisher<SyncError, Never> {
        errorSubject.eraseToAnyPublisher()
    }
    
    // MARK: - Timer for reconciliation
    private var reconciliationTimer: Timer?
    private var pendingReconciliation: Set<UUID> = []
    
    // MARK: - Types
    public enum ConnectionStatus {
        case disconnected
        case connecting
        case connected
        case transferring
        case conflict
        
        var displayName: String {
            switch self {
            case .disconnected:
                return "Getrennt"
            case .connecting:
                return "Verbinde..."
            case .connected:
                return "Verbunden"
            case .transferring:
                return "Übertrage..."
            case .conflict:
                return "Konflikt"
            }
        }
    }
    
    public enum SyncError: LocalizedError {
        case sessionNotAvailable
        case transmissionFailed(Error)
        case conflictResolutionFailed
        case invalidPayload
        case timeoutError
        
        public var errorDescription: String? {
            switch self {
            case .sessionNotAvailable:
                return "WatchConnectivity Session nicht verfügbar"
            case .transmissionFailed(let error):
                return "Übertragung fehlgeschlagen: \(error.localizedDescription)"
            case .conflictResolutionFailed:
                return "Konfliktauflösung fehlgeschlagen"
            case .invalidPayload:
                return "Ungültige Sync-Daten"
            case .timeoutError:
                return "Zeitüberschreitung bei Synchronisation"
            }
        }
    }
    
    // MARK: - Initialization
    override init() {
        self.context = PersistenceController.shared.container.viewContext
        self.isWatchConnectivitySupported = WCSession.isSupported()
        super.init()
        
        // Setup WatchConnectivity
        setupWatchConnectivity()
        
        // Start reconciliation timer
        startReconciliationTimer()
    }
    
    // MARK: - Public API
    
    /// Sendet ein SyncEvent an das andere Gerät
    public func sendSyncEvent(_ event: SyncEvent) async {
        guard event.isValid else {
            errorSubject.send(.invalidPayload)
            return
        }
        
        // Add to pending events
        pendingEvents.append(event)
        await updatePendingActions(for: event, isLocalEvent: true)
        
        do {
            // Convert to message
            let message = try createMessage(from: event)
            
            // Update connection status
            updateConnectionStatus(.transferring)
            
            // Send based on priority with fallback for reachability
            let session = WCSession.default
            if event.type.priority >= 3 { // High priority (start, stop)
                if session.isReachable {
                    try await sendHighPriorityMessage(message)
                } else {
                    // Fallback to background delivery
                    session.transferUserInfo(message)
                }
            } else {
                try await sendRegularMessage(message)
            }
            
            // Mark as sent
            removePendingEvent(event.id)
            updateLastSyncDate()
            updateConnectionStatus(.connected)
            
            // Log sync (privacy-safe)
            logSyncEvent(event, success: true)
            
        } catch {
            // Fallback: use background delivery for high priority when immediate send fails
            if event.type.priority >= 3 {
                let encoder = JSONEncoder()
                encoder.dateEncodingStrategy = .iso8601
                if let data = try? encoder.encode(event),
                   let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                    let wrapper: [String: Any] = [
                        "type": "syncEvent",
                        "payload": json,
                        "timestamp": Date().timeIntervalSince1970,
                        "sourceDevice": currentDevice.rawValue
                    ]
                    WCSession.default.transferUserInfo(wrapper)
                }
            } else {
                errorSubject.send(.transmissionFailed(error))
                updateConnectionStatus(.conflict)
                // Schedule retry for important events
                if event.type.priority >= 3 {
                    scheduleEventRetry(event)
                }
                logSyncEvent(event, success: false, error: error)
            }
        }
    }
    
    /// Verarbeitet eingehende SyncEvents
    public func receiveSyncEvent(_ event: SyncEvent) async {
        guard event.isValid else {
            errorSubject.send(.invalidPayload)
            return
        }
        
        // Check for conflicts
        if await hasConflict(with: event) {
            await resolveConflict(with: event)
            return
        }
        
        // Forward to WorkoutCoordinator
        await workoutCoordinator.handleSyncEvent(event)
        
        // Send acknowledgment for high priority transitions or stop confirmations
        if event.type.priority >= 3 || event.type == .stopConfirmed {
            let ackEvent = SyncEvent.syncAck(
                sourceDevice: currentDevice,
                workoutId: event.workoutId,
                acknowledgedEventId: event.id
            )
            await sendSyncEvent(ackEvent)
        }

        await updatePendingActions(for: event, isLocalEvent: false)
        
        // Update sync state in database
        await updateSyncState(for: event)
        
        // Notify observers immediately on main actor (UI responsive after unlock)
        await MainActor.run {
            self.syncEventSubject.send(event)
        }

        updateLastSyncDate()
        logSyncEvent(event, success: true)
    }
    
    /// Führt eine manuelle Synchronisation durch
    public func performFullSync() async {
        updateConnectionStatus(.transferring)
        
        // Get all pending actions from database
        let pendingActions = await getAllPendingActions()
        
        // Send all pending events
        for action in pendingActions {
            await sendSyncEvent(action)
        }
        
        // Request status update from other device
        if let currentSession = workoutCoordinator.currentSession {
            let statusEvent = SyncEvent.statusUpdate(
                sourceDevice: currentDevice,
                workoutId: currentSession.id!,
                status: currentSession.statusEnum
            )
            await sendSyncEvent(statusEvent)
        }
        
        updateConnectionStatus(.connected)
    }

    /// Fordert vom Gegen-Gerät einen Live-Snapshot der aktuellen Metriken an
    public func requestLiveSnapshot() async {
        guard let session = workoutCoordinator.currentSession,
              WCSession.default.activationState == .activated else { return }
        let msg: [String: Any] = [
            "type": "requestSnapshot",
            "workoutId": session.id?.uuidString ?? "",
            "timestamp": Date().timeIntervalSince1970,
            "sourceDevice": currentDevice.rawValue
        ]
        do {
            try await sendHighPriorityMessage(msg)
        } catch {
            // Nicht kritisch; FullSync/queued UserInfo übernehmen danach
            errorSubject.send(.transmissionFailed(error))
        }
    }
    
    /// Löst Konflikte basierend auf Priority Rules auf
    public func resolveConflicts() async {
        guard !pendingReconciliation.isEmpty else { return }
        
        updateConnectionStatus(.transferring)
        
        for workoutId in pendingReconciliation {
            await resolveConflictForWorkout(workoutId)
        }
        
        pendingReconciliation.removeAll()
        updateConnectionStatus(.connected)
    }
    
    // MARK: - Private Methods
    
    private func setupWatchConnectivity() {
        guard isWatchConnectivitySupported else {
            print("WatchConnectivity not supported on this device")
            return
        }
        
        let session = WCSession.default
        session.delegate = self
        session.activate()
        updateWatchAvailability(session)
    }
    
    private func startReconciliationTimer() {
        reconciliationTimer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                await self?.checkForStaleConflicts()
            }
        }
    }
    
    private func createMessage(from event: SyncEvent) throws -> [String: Any] {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        
        let data = try encoder.encode(event)
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        
        guard let message = json else {
            throw SyncError.invalidPayload
        }
        
        return [
            "type": "syncEvent",
            "payload": message,
            "timestamp": Date().timeIntervalSince1970,
            "sourceDevice": currentDevice.rawValue
        ]
    }
    
    private func sendHighPriorityMessage(_ message: [String: Any]) async throws {
        let session = WCSession.default
        
        guard session.isReachable else {
            throw SyncError.sessionNotAvailable
        }
        
        return try await withCheckedThrowingContinuation { continuation in
            session.sendMessage(message) { _ in
                continuation.resume()
            } errorHandler: { error in
                // Fallback: versuche background delivery statt Nutzerfehler anzuzeigen
                session.transferUserInfo(message)
                continuation.resume()
            }
        }
    }
    
    private func sendRegularMessage(_ message: [String: Any]) async throws {
        let session = WCSession.default
        
        guard session.activationState == .activated else {
            throw SyncError.sessionNotAvailable
        }
        
        updateWatchAvailability(session)
        
        // Use transferUserInfo for background delivery; also try applicationContext for quick state hints
        session.transferUserInfo(message)
        if let workoutId = message["payload"] as? [String: Any],
           let idStr = workoutId["workoutId"] as? String,
           let activityType = workoutId["activityType"] as? String {
            let ctx: [String: Any] = [
                "status": "active",
                "workoutId": idStr,
                "activityType": activityType
            ]
            try? session.updateApplicationContext(ctx)
        }
    }
    
    private func hasConflict(with event: SyncEvent) async -> Bool {
        // Check if we have a pending event of the same type for the same workout
        let conflictingEvents = pendingEvents.filter { pending in
            pending.workoutId == event.workoutId &&
            pending.type == event.type &&
            pending.sourceDevice != event.sourceDevice
        }
        
        return !conflictingEvents.isEmpty
    }
    
    private func resolveConflict(with event: SyncEvent) async {
        // Apply priority rules: Watch wins
        if event.sourceDevice == .watch {
            // Remove conflicting events from our pending queue
            pendingEvents.removeAll { pending in
                pending.workoutId == event.workoutId &&
                pending.type == event.type
            }
            
            // Process the watch event
            await workoutCoordinator.handleSyncEvent(event)
        } else {
            // We're the watch, or phone has priority - ignore the incoming event
            return
        }
        
        // Add to reconciliation queue
        pendingReconciliation.insert(event.workoutId)
        
        updateConnectionStatus(.conflict)
    }
    
    private func resolveConflictForWorkout(_ workoutId: UUID) async {
        // Get session from database
        guard let session = findWorkoutSession(by: workoutId) else { return }
        
        // Apply priority rules based on device and origin
        if session.originDeviceEnum == .watch {
            // Watch started workout - watch has control
            if currentDevice == .phone {
                // Phone defers to watch
                await syncFromWatch(for: session)
            }
        } else {
            // Phone started workout - either device can control
            await syncBidirectional(for: session)
        }
    }
    
    private func syncFromWatch(for session: WorkoutSession) async {
        // Request latest status from watch
        let statusEvent = SyncEvent.statusUpdate(
            sourceDevice: currentDevice,
            workoutId: session.id!,
            status: session.statusEnum
        )
        await sendSyncEvent(statusEvent)
    }
    
    private func syncBidirectional(for session: WorkoutSession) async {
        // Send our current state
        let statusEvent = SyncEvent.statusUpdate(
            sourceDevice: currentDevice,
            workoutId: session.id!,
            status: session.statusEnum
        )
        await sendSyncEvent(statusEvent)
    }
    
    private func updateSyncState(for event: SyncEvent) async {
        guard let session = findWorkoutSession(by: event.workoutId),
              let syncState = session.syncState else { return }
        
        // Update sync state based on source device
        if event.sourceDevice == .watch {
            syncState.watchStatusEnum = .synced
        } else {
            syncState.phoneStatusEnum = .synced
        }
        
        syncState.lastSyncDate = Date()
        
        // Clear any resolved pending actions
        if event.type.requiresConfirmation {
            var pendingActions = syncState.pendingActionsList
            pendingActions.removeAll { $0.type == .stopRequest }
            syncState.pendingActionsList = pendingActions
        }
        
        try? context.save()
    }
    
    // MARK: - Application Context Updates for Watch
    
    public func updateWatchApplicationContext(for workoutSession: WorkoutSession) {
        guard isWatchConnectivitySupported else { return }
        
        let wcSession = WCSession.default
        guard wcSession.activationState == .activated else { return }
        
        let ctx: [String: Any] = [
            "status": workoutSession.statusEnum == .active ? "active" : 
                     workoutSession.statusEnum == .paused ? "paused" : "inactive",
            "workoutId": workoutSession.id!.uuidString,
            "activityType": workoutSession.activityTypeEnum.rawValue
        ]
        
        do {
            try wcSession.updateApplicationContext(ctx)
            print("[Sync] Updated application context for workout: \(workoutSession.id!.uuidString)")
        } catch {
            print("[Sync] Failed to update application context: \(error)")
        }
    }
    
    private func getAllPendingActions() async -> [SyncEvent] {
        let request: NSFetchRequest<SyncState> = SyncState.fetchRequest()
        
        do {
            let syncStates = try context.fetch(request)
            var events: [SyncEvent] = []
            
            for syncState in syncStates {
                guard let session = syncState.session,
                      let sessionId = session.id else { continue }
                
                // Filter in Swift: only non-empty pending actions
                let actions = syncState.pendingActionsList
                guard !actions.isEmpty else { continue }

                for action in actions {
                    let event = createSyncEvent(for: action, workoutId: sessionId)
                    events.append(event)
                }
            }
            
            return events
        } catch {
            print("Failed to fetch pending actions: \(error)")
            return []
        }
    }
    
    private func createSyncEvent(for action: PendingAction, workoutId: UUID) -> SyncEvent {
        switch action.type {
        case .stopRequest:
            return SyncEvent.stopRequested(sourceDevice: currentDevice, workoutId: workoutId)
        case .pauseRequest:
            return SyncEvent.pause(sourceDevice: currentDevice, workoutId: workoutId)
        case .resumeRequest:
            return SyncEvent.resume(sourceDevice: currentDevice, workoutId: workoutId)
        case .startRequest:
            return SyncEvent.start(sourceDevice: currentDevice, workoutId: workoutId, activityType: .running)
        case .stopConfirmed:
            // This should not happen as stopConfirmed is not a pending action
            return SyncEvent.stopRequested(sourceDevice: currentDevice, workoutId: workoutId)
        case .syncStatus:
            return SyncEvent.statusUpdate(sourceDevice: currentDevice, workoutId: workoutId, status: .active)
        case .metricUpdate:
            let metrics = LiveWorkoutMetrics(currentDistance: 0, currentDuration: 0)
            return SyncEvent.metricUpdate(sourceDevice: currentDevice, workoutId: workoutId, metrics: metrics)
        case .acknowledgement:
            let payload = action.payload?["acknowledgedEventId"].flatMap(UUID.init(uuidString:)) ?? UUID()
            return SyncEvent.syncAck(sourceDevice: currentDevice, workoutId: workoutId, acknowledgedEventId: payload)
        }
    }
    
    private func findWorkoutSession(by workoutId: UUID) -> WorkoutSession? {
        let request: NSFetchRequest<WorkoutSession> = WorkoutSession.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", workoutId as CVarArg)
        request.fetchLimit = 1
        
        do {
            let sessions = try context.fetch(request)
            return sessions.first
        } catch {
            print("Failed to find workout session: \(error)")
            return nil
        }
    }
    
    private func checkForStaleConflicts() async {
        // Check for conflicts that are older than 5 seconds
        let staleThreshold = Date().addingTimeInterval(-5.0)
        
        let request: NSFetchRequest<SyncState> = SyncState.fetchRequest()
        request.predicate = NSPredicate(format: "watchStatus == %@ OR phoneStatus == %@", 
                                       WatchSyncStatus.conflict.rawValue, 
                                       PhoneSyncStatus.conflict.rawValue)
        
        do {
            let conflictStates = try context.fetch(request)
            
            for syncState in conflictStates {
                if let lastSync = syncState.lastSyncDate, lastSync < staleThreshold {
                    if let session = syncState.session, let sessionId = session.id {
                        pendingReconciliation.insert(sessionId)
                    }
                }
            }
            
            if !pendingReconciliation.isEmpty {
                await resolveConflicts()
            }
            
        } catch {
            print("Failed to check for stale conflicts: \(error)")
        }
    }
    
    private func scheduleEventRetry(_ event: SyncEvent) {
        // Retry important events after a delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            Task {
                await self.sendSyncEvent(event)
            }
        }
    }
    
    private func removePendingEvent(_ eventId: UUID) {
        pendingEvents.removeAll { $0.id == eventId }
    }
    
    private func updateConnectionStatus(_ status: ConnectionStatus) {
        self.connectionStatus = status
        connectionStatusSubject.send(status)
    }
    
    private func updateLastSyncDate() {
        self.lastSyncDate = Date()
    }
    
    private func updatePendingActions(for event: SyncEvent, isLocalEvent: Bool) async {
        guard let session = findWorkoutSession(by: event.workoutId), let syncState = session.syncState else { return }

        switch event.type {
        case .start:
            if isLocalEvent {
                syncState.addPendingAction(PendingAction(type: .startRequest, sourceDevice: currentDevice))
            } else {
                syncState.removePendingAction(ofType: .startRequest, sourceDevice: event.sourceDevice)
            }
        case .pause:
            if isLocalEvent {
                syncState.addPendingAction(PendingAction(type: .pauseRequest, sourceDevice: currentDevice))
            } else {
                syncState.removePendingAction(ofType: .pauseRequest, sourceDevice: event.sourceDevice)
            }
        case .resume:
            if isLocalEvent {
                syncState.addPendingAction(PendingAction(type: .resumeRequest, sourceDevice: currentDevice))
            } else {
                syncState.removePendingAction(ofType: .resumeRequest, sourceDevice: event.sourceDevice)
            }
        case .stopRequested:
            if isLocalEvent {
                syncState.addPendingAction(PendingAction(type: .stopRequest, sourceDevice: currentDevice))
            } else {
                syncState.removePendingAction(ofType: .stopRequest, sourceDevice: event.sourceDevice)
            }
        case .stopConfirmed:
            syncState.clearAllPendingActions()
        case .statusUpdate, .metricUpdate, .kilometerSegment:
            break
        case .syncAck:
            if case .syncAck(let acknowledgedId) = event.payload {
                syncState.removeAcknowledgement(for: acknowledgedId)
            }
        }

        if event.type.priority >= 3 && !isLocalEvent {
            syncState.addAcknowledgement(for: event.id, sourceDevice: event.sourceDevice)
        }

        try? context.save()
    }
    
    // MARK: - Privacy-Safe Logging
    
    private func logSyncEvent(_ event: SyncEvent, success: Bool, error: Error? = nil) {
        if let error = error {
            logger.logError(error, context: "sync_event_\(event.type.rawValue)", category: .sync)
        } else {
            logger.logSyncEvent(
                "Sync event processed",
                eventType: event.type.rawValue,
                sourceDevice: event.sourceDevice.rawValue,
                success: success,
                level: success ? .info : .error
            )
        }
    }
}

// MARK: - WCSessionDelegate

extension WorkoutSyncService: WCSessionDelegate {
    
    public func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        Task { @MainActor in
            self.isSessionActivated = activationState == .activated
#if os(iOS)
            self.updateWatchAvailability(session)
#endif
            
            if let error = error {
                self.errorSubject.send(.transmissionFailed(error))
                self.updateConnectionStatus(.disconnected)
            } else {
                self.updateConnectionStatus(activationState == .activated ? .connected : .disconnected)
            }
        }
    }
    
    #if os(iOS)
    public func sessionDidBecomeInactive(_ session: WCSession) {
        Task { @MainActor in
            self.updateWatchAvailability(session)
            self.updateConnectionStatus(.disconnected)
        }
    }
    
    public func sessionDidDeactivate(_ session: WCSession) {
        Task { @MainActor in
            self.updateWatchAvailability(session)
            self.updateConnectionStatus(.disconnected)
        }
    }
    #endif
    
    public func sessionReachabilityDidChange(_ session: WCSession) {
        Task { @MainActor in
            self.isSessionReachable = session.isReachable
            self.updateWatchAvailability(session)
            self.updateConnectionStatus(session.isReachable ? .connected : .disconnected)
        }
    }
    
    // MARK: - Message Handling
    
    public func session(_ session: WCSession, didReceiveMessage message: [String : Any], replyHandler: @escaping ([String : Any]) -> Void) {
        Task { @MainActor in
            await handleIncomingMessage(message)
            replyHandler(["status": "received"])
        }
    }
    
    public func session(_ session: WCSession, didReceiveUserInfo userInfo: [String : Any]) {
        Task { @MainActor in
            await handleIncomingMessage(userInfo)
        }
    }

    public func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String : Any]) {
        Task { @MainActor in
            await handleIncomingMessage(applicationContext)
        }
    }

    public func session(_ session: WCSession, didReceiveMessage message: [String : Any]) {
        Task { @MainActor in
            await handleIncomingMessage(message)
        }
    }
    
    private func handleIncomingMessage(_ message: [String: Any]) async {
        // Robust error handling for WatchConnectivity UserInfo loading errors
        guard !message.isEmpty else {
            // Ignore empty messages (can happen with NSFileReadNoSuchFileError)
            return
        }
        
        if let kind = message["type"] as? String, kind == "activeContext" {
            // Update UI immediately from applicationContext
            if let status = message["status"] as? String {
                // If inactive, we can clear any active banners locally
                if status == "inactive" { return }
            }
            if let idStr = message["workoutId"] as? String, let wid = UUID(uuidString: idStr) {
                // Ensure or create a local session shell if needed
                if findWorkoutSession(by: wid) == nil {
                    await workoutCoordinator.createSessionShellFromContext(workoutId: wid, activityRaw: message["activityType"] as? String, source: .watch)
                }
            }
            return
        }
        
        // Handle both new SyncEvent format and legacy WatchSyncService format
        if let type = message["type"] as? String, type == "syncEvent" {
            if let payload = message["payload"] as? [String: Any] {
                do {
                    let data = try JSONSerialization.data(withJSONObject: payload)
                    let decoder = JSONDecoder(); decoder.dateDecodingStrategy = .iso8601
                    let event = try decoder.decode(SyncEvent.self, from: data)
                    
                    // Check if event is stale (older than 5 minutes)
                    if event.isStale {
                        print("[Sync] Ignoring stale event: \(event.type.rawValue) from \(event.sourceDevice.rawValue)")
                        return
                    }
                    
                    await self.receiveSyncEvent(event)
                } catch {
                    // Fallback: Try to parse legacy WatchSyncService format
                    if let eventType = payload["type"] as? String,
                       let workoutIdStr = payload["workoutId"] as? String,
                       let workoutId = UUID(uuidString: workoutIdStr) {
                        await handleLegacyWatchEvent(type: eventType, workoutId: workoutId, payload: payload)
                    } else {
                        // Don't send error for malformed UserInfo - likely from NSFileReadNoSuchFileError
                        print("[Sync] Ignoring malformed UserInfo message (likely from deleted file)")
                    }
                }
            } else {
                // Don't send error for empty payload - likely from NSFileReadNoSuchFileError
                print("[Sync] Ignoring UserInfo message with empty payload")
            }
        } else {
            // Don't send error for unknown message types - likely from NSFileReadNoSuchFileError
            print("[Sync] Ignoring unknown message type: \(message["type"] ?? "unknown")")
        }
    }
    
    private func handleLegacyWatchEvent(type: String, workoutId: UUID, payload: [String: Any]) async {
        switch type {
        case "stopConfirmed":
            // Parse metrics from legacy format
            var metrics: WorkoutSummaryMetrics
            if let stopConfirmed = payload["stopConfirmed"] as? [String: Any],
               let metricsData = stopConfirmed["metrics"] as? [String: Any] {
                let totalDistance = metricsData["totalDistance"] as? Double ?? 0
                let totalDuration = metricsData["totalDuration"] as? TimeInterval ?? 0
                let averagePace = metricsData["averagePace"] as? Double
                let averageHeartRate = metricsData["averageHeartRate"] as? Double
                let caloriesBurned = metricsData["caloriesBurned"] as? Double
                let segmentCount = metricsData["segmentCount"] as? Int ?? 0
                
                metrics = WorkoutSummaryMetrics(
                    totalDistance: totalDistance,
                    totalDuration: totalDuration,
                    averagePace: averagePace,
                    averageHeartRate: averageHeartRate,
                    caloriesBurned: caloriesBurned,
                    segmentCount: segmentCount
                )
            } else {
                // Fallback metrics
                metrics = WorkoutSummaryMetrics(
                    totalDistance: 0,
                    totalDuration: 0,
                    segmentCount: 0
                )
            }
            
            let syncEvent = SyncEvent.stopConfirmed(
                sourceDevice: .watch,
                workoutId: workoutId,
                finalMetrics: metrics
            )
            await receiveSyncEvent(syncEvent)
            
        case "stopRequested":
            let syncEvent = SyncEvent.stopRequested(
                sourceDevice: .watch,
                workoutId: workoutId
            )
            await receiveSyncEvent(syncEvent)
            
        case "pause":
            let syncEvent = SyncEvent.pause(
                sourceDevice: .watch,
                workoutId: workoutId
            )
            await receiveSyncEvent(syncEvent)
            
        case "resume":
            let syncEvent = SyncEvent.resume(
                sourceDevice: .watch,
                workoutId: workoutId
            )
            await receiveSyncEvent(syncEvent)
            
        case "start":
            if let startData = payload["start"] as? [String: Any],
               let activityStr = startData["activityType"] as? String,
               let activityType = WorkoutActivityType(rawValue: activityStr) {
                let syncEvent = SyncEvent.start(
                    sourceDevice: .watch,
                    workoutId: workoutId,
                    activityType: activityType
                )
                await receiveSyncEvent(syncEvent)
            }
            
        default:
            print("Unknown legacy event type: \(type)")
        }
    }
    
#if os(iOS)
    private func updateWatchAvailability(_ session: WCSession) {
        isWatchPaired = session.isPaired
        isWatchAppInstalled = session.isWatchAppInstalled
        if !isWatchPaired || !isWatchAppInstalled {
            updateConnectionStatus(.disconnected)
        }
    }
#else
    private func updateWatchAvailability(_ session: WCSession) { }
#endif
}