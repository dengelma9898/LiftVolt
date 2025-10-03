import Foundation
import WatchConnectivity

final class WatchSyncService: NSObject, WCSessionDelegate {
    static let shared = WatchSyncService()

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

        NotificationCenter.default.post(name: .watchSyncEventReceived,
                                        object: nil,
                                        userInfo: ["type": type, "workoutId": wid])
    }
}

extension Notification.Name {
    static let watchSyncSnapshotRequested = Notification.Name("watchSyncSnapshotRequested")
    static let watchSyncEventReceived = Notification.Name("watchSyncEventReceived")
}


