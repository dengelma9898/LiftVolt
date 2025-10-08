import Foundation
import WatchConnectivity
import Combine

final class WatchSyncService: NSObject, WCSessionDelegate {
    static let shared = WatchSyncService()
    
    // MARK: - Properties
    @Published var hasActiveWorkoutFromiPhone = false
    @Published var activeWorkoutId: UUID?
    @Published var activeWorkoutActivity: WorkoutActivityType?
    @Published var activeWorkoutStatus: String = "inactive"
    
    private override init() {
        super.init()
        if WCSession.isSupported() {
            let session = WCSession.default
            session.delegate = self
            session.activate()
        }
    }

    // MARK: - Public API

    func sendStart(workoutId: UUID, activity: WorkoutActivityType) {
        let payload: [String: Any] = [
            "start": ["activityType": activity.rawValue]
        ]
        sendEvent(type: "start", workoutId: workoutId, payload: payload)
        updateActiveContext(workoutId: workoutId, activity: activity, status: "active")
    }

    func sendStatusUpdate(workoutId: UUID, status: String) {
        let payload: [String: Any] = [
            "statusUpdate": ["status": status]
        ]
        sendEvent(type: "statusUpdate", workoutId: workoutId, payload: payload)
        if let activity = lastActivityType[workoutId] {
            updateActiveContext(workoutId: workoutId, activity: activity, status: status)
        }
    }

    func sendPause(workoutId: UUID) {
        let payload: [String: Any] = [:]
        sendEvent(type: "pause", workoutId: workoutId, payload: payload)
        if let activity = lastActivityType[workoutId] {
            updateActiveContext(workoutId: workoutId, activity: activity, status: "paused")
        }
    }

    func sendResume(workoutId: UUID) {
        let payload: [String: Any] = [:]
        sendEvent(type: "resume", workoutId: workoutId, payload: payload)
        if let activity = lastActivityType[workoutId] {
            updateActiveContext(workoutId: workoutId, activity: activity, status: "active")
        }
    }

    func sendStopRequest(workoutId: UUID) {
        let payload: [String: Any] = [:]
        sendEvent(type: "stopRequested", workoutId: workoutId, payload: payload)
    }

    func sendStopConfirmed(workoutId: UUID,
                           totalDistance: Double,
                           totalDuration: TimeInterval,
                           averagePace: Double?,
                           averageHeartRate: Double?,
                           caloriesBurned: Double?) {
        var metrics: [String: Any] = [
            "totalDistance": totalDistance,
            "totalDuration": totalDuration,
            "segmentCount": 0
        ]
        if let p = averagePace { metrics["averagePace"] = p }
        if let hr = averageHeartRate { metrics["averageHeartRate"] = hr }
        if let cal = caloriesBurned { metrics["caloriesBurned"] = cal }

        let payload: [String: Any] = [
            "stopConfirmed": ["metrics": metrics]
        ]
        sendEvent(type: "stopConfirmed", workoutId: workoutId, payload: payload)
        clearActiveContext()
    }

    func sendMetricUpdate(workoutId: UUID,
                          currentDistance: Double,
                          currentDuration: TimeInterval,
                          currentPace: Double?,
                          liveHeartRate: Double?,
                          caloriesBurned: Double?) {
        var metrics: [String: Any] = [
            "currentDistance": currentDistance,
            "currentDuration": currentDuration
        ]
        if let p = currentPace { metrics["currentPace"] = p }
        if let hr = liveHeartRate { metrics["liveHeartRate"] = hr }
        if let cal = caloriesBurned { metrics["caloriesBurned"] = cal }
        let payload: [String: Any] = [
            "metricUpdate": ["metrics": metrics]
        ]
        sendEvent(type: "metricUpdate", workoutId: workoutId, payload: payload)
    }
    
    func sendKilometerSegment(workoutId: UUID,
                              segmentIndex: Int,
                              avgPace: Double,
                              avgHeartRate: Double,
                              duration: TimeInterval,
                              distance: Double) {
        let segment: [String: Any] = [
            "segmentIndex": segmentIndex,
            "avgPace": avgPace,
            "avgHeartRate": avgHeartRate,
            "duration": duration,
            "distance": distance,
            "startDate": ISO8601DateFormatter().string(from: Date().addingTimeInterval(-duration)),
            "endDate": ISO8601DateFormatter().string(from: Date())
        ]
        let payload: [String: Any] = [
            "kilometerSegment": ["segment": segment]
        ]
        sendEvent(type: "kilometerSegment", workoutId: workoutId, payload: payload)
    }

    // MARK: - Private

    private var lastActivityType: [UUID: WorkoutActivityType] = [:]

    private func sendEvent(type: String, workoutId: UUID, payload: [String: Any]) {
        let event: [String: Any] = [
            "id": UUID().uuidString,
            "type": type,
            "sourceDevice": "watch",
            "timestamp": ISO8601DateFormatter().string(from: Date()),
            "workoutId": workoutId.uuidString,
            "payload": payload
        ]
        let wrapper: [String: Any] = [
            "type": "syncEvent",
            "payload": event,
            "timestamp": Date().timeIntervalSince1970,
            "sourceDevice": "watch"
        ]

        let session = WCSession.default
        if session.isReachable {
            session.sendMessage(wrapper, replyHandler: nil, errorHandler: nil)
        } else {
            session.transferUserInfo(wrapper)
        }
        if type == "start", let start = payload["start"] as? [String: Any], let raw = start["activityType"] as? String, let a = WorkoutActivityType(rawValue: raw) {
            lastActivityType[workoutId] = a
        }
    }

    private func updateActiveContext(workoutId: UUID, activity: WorkoutActivityType, status: String) {
        let ctx: [String: Any] = [
            "type": "activeContext",
            "workoutId": workoutId.uuidString,
            "activityType": activity.rawValue,
            "status": status
        ]
        if WCSession.default.activationState == .activated {
            try? WCSession.default.updateApplicationContext(ctx)
        }
    }

    private func clearActiveContext() {
        let ctx: [String: Any] = [
            "type": "activeContext",
            "status": "inactive"
        ]
        if WCSession.default.activationState == .activated {
            try? WCSession.default.updateApplicationContext(ctx)
        }
    }

    // MARK: - WCSessionDelegate
    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {}
    
    @objc func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String : Any]) {
        // Handle incoming application context from iPhone
        handleIncomingApplicationContext(applicationContext)
    }

    func session(_ session: WCSession, didReceiveUserInfo userInfo: [String : Any]) {
        handleIncoming(wrapper: userInfo)
    }

    func session(_ session: WCSession, didReceiveMessage message: [String : Any]) {
        if let type = message["type"] as? String, type == "requestSnapshot" {
            if let idStr = message["workoutId"] as? String, let wid = UUID(uuidString: idStr) {
                NotificationCenter.default.post(name: .watchSyncSnapshotRequested, object: wid)
            }
        } else {
            handleIncoming(wrapper: message)
        }
    }

    func session(_ session: WCSession, didReceiveMessage message: [String : Any], replyHandler: @escaping ([String : Any]) -> Void) {
        if let type = message["type"] as? String, type == "requestSnapshot" {
            if let idStr = message["workoutId"] as? String, let wid = UUID(uuidString: idStr) {
                NotificationCenter.default.post(name: .watchSyncSnapshotRequested, object: wid)
            }
            replyHandler(["status": "ok"])
        } else {
            handleIncoming(wrapper: message)
            replyHandler(["status": "ok"]) // allgemeines Ack, um DeliveryFailed zu vermeiden
        }
    }

    // MARK: - Incoming sync events from iPhone
    private func handleIncoming(wrapper: [String: Any]) {
        guard let t = wrapper["type"] as? String, t == "syncEvent",
              let payload = wrapper["payload"] as? [String: Any],
              let type = payload["type"] as? String,
              let workoutIdStr = payload["workoutId"] as? String,
              let wid = UUID(uuidString: workoutIdStr) else { return }

        // Handle stopConfirmed - just reset state, no summary needed
        if type == "stopConfirmed" {
            DispatchQueue.main.async {
                self.hasActiveWorkoutFromiPhone = false
                self.activeWorkoutId = nil
                self.activeWorkoutActivity = nil
                self.activeWorkoutStatus = "inactive"
            }
            
            NotificationCenter.default.post(
                name: .watchActiveWorkoutFromiPhone,
                object: nil,
                userInfo: ["status": "inactive"]
            )
            return
        }

        NotificationCenter.default.post(name: .watchSyncEventReceived,
                                        object: nil,
                                        userInfo: ["type": type, "workoutId": wid])
    }
    
    
    private func handleIncomingApplicationContext(_ context: [String: Any]) {
        // Check if this is an active workout context from iPhone
        if let status = context["status"] as? String,
           let workoutIdStr = context["workoutId"] as? String,
           let workoutId = UUID(uuidString: workoutIdStr),
           let activityStr = context["activityType"] as? String,
           let activity = WorkoutActivityType(rawValue: activityStr) {
            
            DispatchQueue.main.async {
                self.activeWorkoutId = workoutId
                self.activeWorkoutActivity = activity
                self.activeWorkoutStatus = status
                self.hasActiveWorkoutFromiPhone = (status == "active" || status == "paused")
            }
            
            // Post notification for UI updates
            DispatchQueue.main.async {
                NotificationCenter.default.post(
                    name: .watchActiveWorkoutFromiPhone,
                    object: nil,
                    userInfo: [
                        "workoutId": workoutId,
                        "activity": activity,
                        "status": status
                    ]
                )
            }
        } else if let status = context["status"] as? String, status == "inactive" {
            // iPhone workout ended
            DispatchQueue.main.async {
                self.hasActiveWorkoutFromiPhone = false
                self.activeWorkoutId = nil
                self.activeWorkoutActivity = nil
                self.activeWorkoutStatus = "inactive"
            }
            
            DispatchQueue.main.async {
                NotificationCenter.default.post(
                    name: .watchActiveWorkoutFromiPhone,
                    object: nil,
                    userInfo: ["status": "inactive"]
                )
            }
        }
    }
    
    // MARK: - Public Methods for iPhone Workout Control
    
    func pauseiPhoneWorkout() {
        guard let workoutId = activeWorkoutId else { return }
        sendPause(workoutId: workoutId)
    }
    
    func resumeiPhoneWorkout() {
        guard let workoutId = activeWorkoutId else { return }
        sendResume(workoutId: workoutId)
    }
    
    func stopiPhoneWorkout() {
        guard let workoutId = activeWorkoutId else { return }
        sendStopRequest(workoutId: workoutId)
    }
}

extension Notification.Name {
    static let watchSyncSnapshotRequested = Notification.Name("watchSyncSnapshotRequested")
    static let watchSyncEventReceived = Notification.Name("watchSyncEventReceived")
    static let watchActiveWorkoutFromiPhone = Notification.Name("watchActiveWorkoutFromiPhone")
}


