import Foundation
import Observation

@MainActor
@Observable
final class PreferencesService {
    static let shared = PreferencesService()
    
    private let defaults: UserDefaults
    
    private init() {
        // Verwende Standard UserDefaults (App Group entfernt wegen CFPrefsPlistSource Problemen)
        self.defaults = .standard
        
        // Initialisiere Default-Werte beim ersten Start
        initializeDefaults()
    }
    
    private func initializeDefaults() {
        // Speech rate entfernt - keine Initialisierung nötig
        if defaults.object(forKey: Keys.notificationsEnabled) == nil {
            defaults.set(true, forKey: Keys.notificationsEnabled)
        }
        if defaults.object(forKey: Keys.voiceSummaryEnabled) == nil {
            defaults.set(true, forKey: Keys.voiceSummaryEnabled)
        }
        if defaults.object(forKey: Keys.hapticsEnabled) == nil {
            defaults.set(true, forKey: Keys.hapticsEnabled)
        }
    }
    private enum Keys {
        static let notificationsEnabled = "notificationsEnabled"
        static let voiceSummaryEnabled = "voiceSummaryEnabled"
        static let localeIdentifier = "localeIdentifier"
        static let speechRate = "speechRate"
        static let hapticsEnabled = "hapticsEnabled"
    }

    var notificationsEnabled: Bool {
        get { defaults.object(forKey: Keys.notificationsEnabled) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Keys.notificationsEnabled) }
    }
    
    // Computed properties für Kompatibilität
    var watchNotificationsEnabled: Bool {
        get { notificationsEnabled }
        set { notificationsEnabled = newValue }
    }

    var iPhoneNotificationsEnabled: Bool {
        get { notificationsEnabled }
        set { notificationsEnabled = newValue }
    }

    var voiceSummaryEnabled: Bool {
        get { defaults.object(forKey: Keys.voiceSummaryEnabled) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Keys.voiceSummaryEnabled) }
    }

    var localeIdentifier: String? {
        get { defaults.string(forKey: Keys.localeIdentifier) }
        set { defaults.set(newValue, forKey: Keys.localeIdentifier) }
    }

    // Speech rate entfernt - verwende normale Geschwindigkeit (0.5)
    var speechRate: Double {
        get { 0.5 } // Feste normale Sprechgeschwindigkeit
        set { } // Ignoriere Setter
    }

    var hapticsEnabled: Bool {
        get { defaults.object(forKey: Keys.hapticsEnabled) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Keys.hapticsEnabled) }
    }
}


