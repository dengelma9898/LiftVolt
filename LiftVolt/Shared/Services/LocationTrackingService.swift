#if os(iOS)
import Foundation
import CoreLocation
import Observation

@Observable
@MainActor
public final class LocationTrackingService: NSObject, CLLocationManagerDelegate {
    public static let shared = LocationTrackingService()
    
    private let locationManager = CLLocationManager()
    public private(set) var isTracking: Bool = false
    private var lastLocation: CLLocation?
    private var pendingDeltaMeters: CLLocationDistance = 0
    public private(set) var lastHorizontalAccuracy: CLLocationAccuracy?
    private var didTriggerSignificantChangeFallback = false
    
    /// Wird bei jedem validierten Distanzinkrement (in Metern) aufgerufen
    public var onDistanceDelta: ((CLLocationDistance) -> Void)?
    
    private override init() {
        super.init()
        locationManager.delegate = self
        locationManager.activityType = .fitness
        locationManager.desiredAccuracy = kCLLocationAccuracyBestForNavigation
        locationManager.distanceFilter = 1 // Meter
        locationManager.pausesLocationUpdatesAutomatically = true
    }
    
    // MARK: - Control
    
    public func start() {
        let status = locationManager.authorizationStatus
        if status == .notDetermined {
            locationManager.requestWhenInUseAuthorization()
        }
        let accuracyAuth = locationManager.accuracyAuthorization
        print("[Location] start tracking (status=\(status.rawValue), accuracyAuth=\(accuracyAuth == .fullAccuracy ? "full" : "reduced"))")
        isTracking = true
        lastLocation = nil
        pendingDeltaMeters = 0
        lastHorizontalAccuracy = nil
        locationManager.allowsBackgroundLocationUpdates = true
        locationManager.startUpdatingLocation()
        didTriggerSignificantChangeFallback = false
        NotificationCenter.default.post(name: .locationServiceUpdated, object: nil)
        
        if #available(iOS 14.0, *), accuracyAuth == .reducedAccuracy {
            locationManager.requestTemporaryFullAccuracyAuthorization(withPurposeKey: "LocationPurposeWorkout") { error in
                if let error = error {
                    print("[Location] temporary full accuracy failed: \(error.localizedDescription)")
                } else {
                    print("[Location] temporary full accuracy granted")
                }
            }
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 8) { [weak self] in
            guard let self = self else { return }
            if self.isTracking && self.lastLocation == nil {
                print("[Location] fallback -> startMonitoringSignificantLocationChanges")
                self.locationManager.startMonitoringSignificantLocationChanges()
                self.didTriggerSignificantChangeFallback = true
                NotificationCenter.default.post(name: .locationServiceUpdated, object: nil)
            }
        }
    }
    
    public func pause() {
        print("[Location] pause tracking")
        isTracking = false
        locationManager.stopUpdatingLocation()
        locationManager.stopMonitoringSignificantLocationChanges()
        pendingDeltaMeters = 0
        lastHorizontalAccuracy = nil
        didTriggerSignificantChangeFallback = false
        NotificationCenter.default.post(name: .locationServiceUpdated, object: nil)
    }
    
    public func resume() {
        print("[Location] resume tracking")
        isTracking = true
        pendingDeltaMeters = 0
        lastHorizontalAccuracy = nil
        locationManager.startUpdatingLocation()
        NotificationCenter.default.post(name: .locationServiceUpdated, object: nil)
    }
    
    public func stop() {
        print("[Location] stop tracking")
        isTracking = false
        locationManager.stopUpdatingLocation()
        locationManager.stopMonitoringSignificantLocationChanges()
        lastLocation = nil
        onDistanceDelta = nil
        pendingDeltaMeters = 0
        locationManager.allowsBackgroundLocationUpdates = false
        lastHorizontalAccuracy = nil
        didTriggerSignificantChangeFallback = false
        NotificationCenter.default.post(name: .locationServiceUpdated, object: nil)
    }
    
    // MARK: - CLLocationManagerDelegate
    
    public func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard isTracking, let newLocation = locations.last else { return }
        // Qualitätsfilter
        guard newLocation.horizontalAccuracy >= 0, newLocation.horizontalAccuracy <= 100 else {
            print("[Location] discard update: acc=\(Int(newLocation.horizontalAccuracy))m > 100m")
            return
        }
        
        if let last = lastLocation {
            let delta = newLocation.distance(from: last)
            // Grundlegende Outlier-Filterung (ignoriert unrealistische Sprünge)
            if delta > 0 && delta < 200 {
                print("[Location] delta=\(String(format: "%.1f", delta))m, acc=\(Int(newLocation.horizontalAccuracy))m, speed=\(String(format: "%.2f", newLocation.speed))m/s")
                pendingDeltaMeters += delta
                if pendingDeltaMeters >= 10 {
                    let steps = floor(pendingDeltaMeters / 10.0)
                    let emit = steps * 10.0
                    pendingDeltaMeters -= emit
                    print("[Location] emit=\(String(format: "%.0f", emit))m (10m-steps), remainder=\(String(format: "%.1f", pendingDeltaMeters))m")
                    onDistanceDelta?(emit)
                }
            } else {
                print("[Location] discard delta=\(String(format: "%.1f", delta))m (outlier)")
            }
        }
        lastLocation = newLocation
        if lastHorizontalAccuracy == nil {
            lastHorizontalAccuracy = newLocation.horizontalAccuracy
        }
        NotificationCenter.default.post(name: .locationServiceUpdated, object: nil)
    }
    
    public func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus) {
        let acc = manager.accuracyAuthorization
        let accStr = (acc == .fullAccuracy ? "full" : "reduced")
        print("[Location] authorization changed -> \(status.rawValue), accuracyAuth=\(accStr)")
        NotificationCenter.default.post(name: .locationServiceUpdated, object: nil)
    }

    public func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        print("[Location] didFailWithError: \(error.localizedDescription)")
    }
}

extension LocationTrackingService {
    public var didFallbackToSignificantChanges: Bool { didTriggerSignificantChangeFallback }
}
#endif


