//
//  WorkoutSessionViewModel.swift
//  LiftVolt
//
//  Created by LiftVolt Agent on 2025-09-29.
//

import Foundation
import Observation
import Combine
import HealthKit
import CoreLocation

@Observable
@MainActor
public final class WorkoutSessionViewModel {
    // MARK: - Dependencies
    private let workoutCoordinator = WorkoutCoordinator.shared
    private let authService = HealthKitAuthorizationService.shared
    private let syncService = WorkoutSyncService.shared
    private let summaryBuilder = WorkoutSummaryBuilder.shared
    
    // MARK: - Published Properties
    public private(set) var currentSession: WorkoutSession?
    public private(set) var sessionStatus: WorkoutStatus = .planned
    public private(set) var liveMetrics: LiveWorkoutMetrics?
    public private(set) var isAuthorized: Bool = false
    public private(set) var isConnected: Bool = false
    public private(set) var errorMessage: String?
    public private(set) var isLoading: Bool = false
    public private(set) var lastCompletedSession: WorkoutSession?
#if os(iOS)
    public private(set) var locationAccuracy: CLLocationAccuracy?
    public private(set) var isLocationTrackingActive: Bool = false
    public var isWatchConnectivitySupported: Bool {
        syncService.isWatchConnectivitySupported
    }
    public var isWatchPaired: Bool {
        syncService.isWatchPaired
    }
    public var isWatchAppInstalled: Bool {
        syncService.isWatchAppInstalled
    }
    public var didFallbackToSignificantChanges: Bool {
        LocationTrackingService.shared.didFallbackToSignificantChanges
    }
#endif
    
    // UI State
    public var showStopConfirmation: Bool = false
    public var showAuthorizationPrompt: Bool = false
    public var showErrorAlert: Bool = false
    
    // MARK: - Cancellables
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Initialization
    public init() {
        setupBindings()
        checkInitialState()
    }
    
    // MARK: - Public API
    
    /// Startet eine neue Workout-Session
    public func startWorkout(activityType: WorkoutActivityType) async {
        guard !isLoading else { return }
        
        // Check authorization first
        guard await checkAndRequestAuthorization() else {
            showAuthorizationPrompt = true
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        do {
            try await workoutCoordinator.startSession(activityType: activityType)
        } catch {
            handleError(error)
        }
        
        isLoading = false
    }
    
    /// Pausiert die aktuelle Session
    public func pauseWorkout() async {
        guard !isLoading && currentSession != nil else { return }
        
        isLoading = true
        
        do {
            try await workoutCoordinator.pauseSession()
        } catch {
            handleError(error)
        }
        
        isLoading = false
    }
    
    /// Setzt eine pausierte Session fort
    public func resumeWorkout() async {
        guard !isLoading && currentSession != nil else { return }
        
        isLoading = true
        
        do {
            try await workoutCoordinator.resumeSession()
        } catch {
            handleError(error)
        }
        
        isLoading = false
    }
    
    /// Fordert das Beenden der Session an
    public func requestStopWorkout() async {
        guard !isLoading && currentSession != nil else { return }
        
        do {
            try await workoutCoordinator.requestStop()
            showStopConfirmation = true
        } catch {
            handleError(error)
        }
    }
    
    /// Bestätigt das Beenden der Session
    public func confirmStopWorkout() async {
        guard !isLoading && currentSession != nil else { return }
        
        isLoading = true
        showStopConfirmation = false
        
        do {
            try await workoutCoordinator.confirmStop()
        } catch {
            handleError(error)
        }
        
        isLoading = false
    }
    
    /// Bricht die Stop-Bestätigung ab
    public func cancelStopWorkout() {
        showStopConfirmation = false
    }
    
    /// Fordert HealthKit-Berechtigung an
    public func requestAuthorization() async {
        isLoading = true
        
        do {
            try await authService.requestFullAuthorization()
            isAuthorized = true
            showAuthorizationPrompt = false
        } catch {
            handleError(error)
        }
        
        isLoading = false
    }
    
    /// Schließt Auth-Prompt ohne Berechtigung
    public func dismissAuthorizationPrompt() {
        showAuthorizationPrompt = false
    }
    
    /// Schließt Fehler-Alert
    public func dismissError() {
        showErrorAlert = false
        errorMessage = nil
    }
    
    /// Führt eine manuelle Synchronisation durch
    public func syncWithOtherDevice() async {
        await syncService.performFullSync()
    }
    
    // MARK: - Computed Properties
    
    public var canStartWorkout: Bool {
        return isAuthorized && currentSession == nil && !isLoading
    }
    
    public var canPauseWorkout: Bool {
        return currentSession?.statusEnum == .active && !isLoading
    }
    
    public var canResumeWorkout: Bool {
        return currentSession?.statusEnum == .paused && !isLoading
    }
    
    public var canStopWorkout: Bool {
        return (currentSession?.statusEnum == .active || currentSession?.statusEnum == .paused) && !isLoading
    }
    
    public var formattedDistance: String {
        guard let distance = liveMetrics?.currentDistance else { return "0.00 km" }
        return String(format: "%.2f km", distance / 1000.0)
    }
    
    public var formattedDuration: String {
        guard let duration = liveMetrics?.currentDuration else { return "0:00" }
        
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
    
    public var formattedPace: String {
        guard let pace = liveMetrics?.currentPace else { return "--:--" }
        
        let pacePerKm = pace * 1000.0
        let minutes = Int(pacePerKm) / 60
        let seconds = Int(pacePerKm) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
    
    public var formattedHeartRate: String {
        guard let hr = liveMetrics?.liveHeartRate else { return "--" }
        return String(format: "%.0f", hr)
    }
    
    public var formattedCalories: String {
        guard let calories = liveMetrics?.caloriesBurned else { return "--" }
        return String(format: "%.0f", calories)
    }
    
    public var connectionStatusText: String {
        return syncService.connectionStatus.displayName
    }
    
    public var isConnectedToOtherDevice: Bool {
        return syncService.connectionStatus == .connected
    }
    
    // MARK: - Private Methods
    
    private func setupBindings() {
        // Bind to WorkoutCoordinator updates
        workoutCoordinator.sessionUpdates
            .receive(on: DispatchQueue.main)
            .sink { [weak self] update in
                self?.handleSessionUpdate(update)
            }
            .store(in: &cancellables)
        
        // Bind to WorkoutCoordinator errors
        workoutCoordinator.errors
            .receive(on: DispatchQueue.main)
            .sink { [weak self] error in
                self?.handleError(error)
            }
            .store(in: &cancellables)
        
        // Bind to SyncService connection status
        syncService.connectionStatusUpdates
            .receive(on: DispatchQueue.main)
            .sink { [weak self] status in
                self?.isConnected = status == .connected
            }
            .store(in: &cancellables)
        
        // Bind to SyncService errors
        syncService.errorUpdates
            .receive(on: DispatchQueue.main)
            .sink { [weak self] error in
                self?.handleError(error)
            }
            .store(in: &cancellables)
        
        // Beobachte Location Tracking Service
        NotificationCenter.default.publisher(for: .locationServiceUpdated)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.refreshLocationState()
            }
            .store(in: &cancellables)
    }
    
    private func checkInitialState() {
        Task {
            // Check authorization status
            isAuthorized = await authService.checkAuthorizationStatus()
            
            // Update current session
            currentSession = workoutCoordinator.currentSession
            sessionStatus = currentSession?.statusEnum ?? .planned
            
            refreshLocationState()
            
            // Update live metrics if session is active
            if let session = currentSession {
                liveMetrics = summaryBuilder.calculateLiveMetrics(for: session)
            }
        }
    }
    
    private func checkAndRequestAuthorization() async -> Bool {
        if await authService.checkAuthorizationStatus() {
            isAuthorized = true
            return true
        }
        return false
    }
    
    private func handleSessionUpdate(_ update: WorkoutCoordinator.WorkoutSessionUpdate) {
        switch update {
        case .sessionStarted(let session):
            currentSession = session
            sessionStatus = session.statusEnum
            liveMetrics = summaryBuilder.calculateLiveMetrics(for: session)
            refreshLocationState()
            
        case .sessionPaused(let session):
            currentSession = session
            sessionStatus = .paused
            refreshLocationState()
            
        case .sessionResumed(let session):
            currentSession = session
            sessionStatus = .active
            refreshLocationState()
            
        case .sessionCompleted(let session):
            lastCompletedSession = session
            currentSession = nil
            sessionStatus = .completed
            liveMetrics = nil
            refreshLocationState()
            
        case .sessionCancelled(_):
            currentSession = nil
            sessionStatus = .cancelled
            liveMetrics = nil
            refreshLocationState()
            
        case .metricsUpdated(let session, let metrics):
            if session == currentSession {
                liveMetrics = metrics
            }
            
        case .syncEventReceived(_):
            // Handle sync event updates if needed
            break
        }
    }
    
    private func handleError(_ error: Error) {
        if let workoutError = error as? WorkoutCoordinator.WorkoutCoordinatorError {
            errorMessage = workoutError.errorDescription
        } else if let authError = error as? HealthKitAuthorizationService.AuthorizationError {
            errorMessage = authError.errorDescription
        } else if let syncError = error as? WorkoutSyncService.SyncError {
            // Nicht-störende Sync-Fehler nicht anzeigen (kurzlebige Transport-/Decode-Issues)
            switch syncError {
            case .invalidPayload, .sessionNotAvailable, .timeoutError:
                return
            default:
                errorMessage = syncError.errorDescription
            }
        } else {
            errorMessage = error.localizedDescription
        }
        
        showErrorAlert = true
    }
    
    private func refreshLocationState() {
#if os(iOS)
        let service = LocationTrackingService.shared
        locationAccuracy = service.lastHorizontalAccuracy
        isLocationTrackingActive = service.isTracking
#else
        locationAccuracy = nil
        isLocationTrackingActive = false
#endif
    }
}

extension Notification.Name {
    static let locationServiceUpdated = Notification.Name("locationServiceUpdated")
}