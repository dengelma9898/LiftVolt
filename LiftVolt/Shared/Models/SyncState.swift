import Foundation
import CoreData

// MARK: - Sync State Enums

public enum WatchSyncStatus: String, CaseIterable {
    case disconnected = "disconnected"
    case connecting = "connecting"
    case synced = "synced"
    case conflict = "conflict"
    
    var displayName: String {
        switch self {
        case .disconnected:
            return "Getrennt"
        case .connecting:
            return "Verbinde..."
        case .synced:
            return "Synchronisiert"
        case .conflict:
            return "Konflikt"
        }
    }
    
    var isHealthy: Bool {
        return self == .synced
    }
    
    var requiresAttention: Bool {
        return self == .conflict
    }
}

public enum PhoneSyncStatus: String, CaseIterable {
    case inactive = "inactive"
    case synced = "synced"
    case conflict = "conflict"
    
    var displayName: String {
        switch self {
        case .inactive:
            return "Inaktiv"
        case .synced:
            return "Synchronisiert"
        case .conflict:
            return "Konflikt"
        }
    }
    
    var isHealthy: Bool {
        return self == .synced
    }
}

public enum SyncActionType: String, CaseIterable, Codable {
    case startRequest = "startRequest"
    case pauseRequest = "pauseRequest"
    case resumeRequest = "resumeRequest"
    case stopRequest = "stopRequest"
    case stopConfirmed = "stopConfirmed"
    case syncStatus = "syncStatus"
    case metricUpdate = "metricUpdate"
    
    var displayName: String {
        switch self {
        case .startRequest:
            return "Start angefordert"
        case .pauseRequest:
            return "Pause angefordert"
        case .resumeRequest:
            return "Fortsetzen angefordert"
        case .stopRequest:
            return "Stop angefordert"
        case .stopConfirmed:
            return "Stop bestätigt"
        case .syncStatus:
            return "Status-Sync"
        case .metricUpdate:
            return "Metriken-Update"
        }
    }
    
    var priority: Int {
        switch self {
        case .stopConfirmed:
            return 5
        case .stopRequest:
            return 4
        case .startRequest:
            return 3
        case .pauseRequest, .resumeRequest:
            return 2
        case .metricUpdate, .syncStatus:
            return 1
        }
    }
}

public struct PendingAction: Codable {
    public let id: UUID
    public let type: SyncActionType
    public let sourceDevice: DeviceType
    public let timestamp: Date
    public let payload: [String: String]?
    public let retryCount: Int
    
    public init(type: SyncActionType, sourceDevice: DeviceType, payload: [String: String]? = nil) {
        self.id = UUID()
        self.type = type
        self.sourceDevice = sourceDevice
        self.timestamp = Date()
        self.payload = payload
        self.retryCount = 0
    }
    
    public func withIncrementedRetry() -> PendingAction {
        return PendingAction(
            id: self.id,
            type: self.type,
            sourceDevice: self.sourceDevice,
            timestamp: self.timestamp,
            payload: self.payload,
            retryCount: self.retryCount + 1
        )
    }
    
    private init(id: UUID, type: SyncActionType, sourceDevice: DeviceType, timestamp: Date, payload: [String: String]?, retryCount: Int) {
        self.id = id
        self.type = type
        self.sourceDevice = sourceDevice
        self.timestamp = timestamp
        self.payload = payload
        self.retryCount = retryCount
    }
}

// MARK: - SyncState Extension

extension SyncState {
    
    // MARK: - Computed Properties
    
    public var watchStatusEnum: WatchSyncStatus {
        get {
            return WatchSyncStatus(rawValue: watchStatus ?? "") ?? .disconnected
        }
        set {
            watchStatus = newValue.rawValue
        }
    }
    
    public var phoneStatusEnum: PhoneSyncStatus {
        get {
            return PhoneSyncStatus(rawValue: phoneStatus ?? "") ?? .inactive
        }
        set {
            phoneStatus = newValue.rawValue
        }
    }
    
    public var pendingActionsList: [PendingAction] {
        get {
            guard let data = pendingActions as? Data else { return [] }
            do {
                return try JSONDecoder().decode([PendingAction].self, from: data)
            } catch {
                print("Failed to decode pending actions: \(error)")
                return []
            }
        }
        set {
            do {
                let data = try JSONEncoder().encode(newValue)
                pendingActions = data as NSData
            } catch {
                print("Failed to encode pending actions: \(error)")
                pendingActions = nil
            }
        }
    }
    
    // MARK: - Validation Methods
    
    public func validateSyncState() -> Bool {
        // If watch status is conflict, there must be pending actions
        if watchStatusEnum == .conflict {
            return !pendingActionsList.isEmpty
        }
        
        // lastSyncDate should be recent for active workouts
        if let session = session, session.isActive {
            let fiveMinutesAgo = Date().addingTimeInterval(-300) // 5 minutes
            return lastSyncDate ?? Date.distantPast > fiveMinutesAgo
        }
        
        return true
    }
    
    public var isInSync: Bool {
        return watchStatusEnum.isHealthy && phoneStatusEnum.isHealthy
    }
    
    public var hasConflict: Bool {
        return watchStatusEnum == .conflict || phoneStatusEnum == .conflict
    }
    
    public var isStale: Bool {
        let tenMinutesAgo = Date().addingTimeInterval(-600) // 10 minutes
        return lastSyncDate ?? Date.distantPast < tenMinutesAgo
    }
    
    // MARK: - Pending Actions Management
    
    public func addPendingAction(_ action: PendingAction) {
        var actions = pendingActionsList
        
        // Remove any existing action of the same type from the same device
        actions.removeAll { $0.type == action.type && $0.sourceDevice == action.sourceDevice }
        
        // Add new action
        actions.append(action)
        
        // Sort by priority and timestamp
        actions.sort { first, second in
            if first.type.priority != second.type.priority {
                return first.type.priority > second.type.priority
            }
            return first.timestamp < second.timestamp
        }
        
        pendingActionsList = actions
        
        // Update sync status to conflict if not already
        if watchStatusEnum != .conflict {
            watchStatusEnum = .conflict
        }
    }
    
    public func removePendingAction(withId id: UUID) {
        var actions = pendingActionsList
        actions.removeAll { $0.id == id }
        pendingActionsList = actions
        
        // If no more pending actions, clear conflict status
        if actions.isEmpty && watchStatusEnum == .conflict {
            watchStatusEnum = .synced
        }
    }
    
    public func clearAllPendingActions() {
        pendingActionsList = []
        
        // Clear conflict status
        if watchStatusEnum == .conflict {
            watchStatusEnum = .synced
        }
        if phoneStatusEnum == .conflict {
            phoneStatusEnum = .synced
        }
    }
    
    public func getHighestPriorityAction() -> PendingAction? {
        return pendingActionsList.first
    }
    
    public func getPendingActions(ofType type: SyncActionType) -> [PendingAction] {
        return pendingActionsList.filter { $0.type == type }
    }
    
    public func getPendingActions(fromDevice device: DeviceType) -> [PendingAction] {
        return pendingActionsList.filter { $0.sourceDevice == device }
    }
    
    // MARK: - Conflict Resolution
    
    public func resolveConflict(prioritizeWatch: Bool = true) {
        var watchActions = getPendingActions(fromDevice: .watch)
        var phoneActions = getPendingActions(fromDevice: .phone)
        
        if prioritizeWatch && !watchActions.isEmpty {
            // Watch wins - remove conflicting phone actions
            phoneActions.removeAll { phoneAction in
                watchActions.contains { $0.type == phoneAction.type }
            }
            pendingActionsList = watchActions + phoneActions
        } else if !phoneActions.isEmpty {
            // Phone wins - remove conflicting watch actions
            watchActions.removeAll { watchAction in
                phoneActions.contains { $0.type == watchAction.type }
            }
            pendingActionsList = phoneActions + watchActions
        }
        
        // Update status
        if pendingActionsList.isEmpty {
            watchStatusEnum = .synced
            phoneStatusEnum = .synced
        }
    }
    
    // MARK: - Status Updates
    
    public func updateSyncSuccessful() {
        lastSyncDate = Date()
        watchStatusEnum = .synced
        phoneStatusEnum = .synced
        clearAllPendingActions()
    }
    
    public func updateConnectionLost() {
        watchStatusEnum = .disconnected
        // Don't change phone status - it may still be active
    }
    
    public func updateReconnecting() {
        if watchStatusEnum == .disconnected {
            watchStatusEnum = .connecting
        }
    }
    
    public func markAsStale() {
        if watchStatusEnum == .synced {
            watchStatusEnum = .connecting
        }
    }
    
    // MARK: - Retry Logic
    
    public func retryFailedAction(actionId: UUID) -> Bool {
        guard let actionIndex = pendingActionsList.firstIndex(where: { $0.id == actionId }) else {
            return false
        }
        
        let action = pendingActionsList[actionIndex]
        
        // Max 3 retries
        if action.retryCount >= 3 {
            removePendingAction(withId: actionId)
            return false
        }
        
        // Update action with incremented retry count
        pendingActionsList[actionIndex] = action.withIncrementedRetry()
        return true
    }
    
    // MARK: - Core Data Lifecycle
    // Note: In Swift 6 and iOS 26/watchOS 26, Core Data lifecycle methods
    // must be nonisolated to work with actor isolation properly
    
    nonisolated public override func awakeFromInsert() {
        super.awakeFromInsert()
        
        // Set default values asynchronously on MainActor if needed
        Task { @MainActor [weak self] in
            guard let self = self else { return }
            
            if self.id == nil {
                self.id = UUID()
            }
            
            if self.lastSyncDate == nil {
                self.lastSyncDate = Date()
            }
            
            if self.watchStatus == nil {
                self.watchStatusEnum = .disconnected
            }
            
            if self.phoneStatus == nil {
                self.phoneStatusEnum = .inactive
            }
            
            if self.pendingActions == nil {
                self.pendingActionsList = []
            }
        }
    }
}

// MARK: - Identifiable Conformance
// Note: Core Data automatically generates Identifiable conformance
