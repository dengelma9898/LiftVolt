import Foundation
import CoreData

// Zusätzliche Helfer für Darstellung und Validierung ohne Duplikation der durch Codegen erzeugten Klassen
extension WorkoutSegment {
    public var paceFormatted: String {
        guard avgPace > 0 else { return "--:--" }
        let minutes = Int(avgPace) / 60
        let seconds = Int(avgPace) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }

    public var durationFormatted: String {
        let hours = Int(duration) / 3600
        let minutes = Int(duration) % 3600 / 60
        let seconds = Int(duration) % 60
        if hours > 0 { return String(format: "%d:%02d:%02d", hours, minutes, seconds) }
        return String(format: "%d:%02d", minutes, seconds)
    }
}





