# HealthKit Authorization Flow

## Goal
Sicherstellen, dass iOS- und watchOS-App die erforderlichen HealthKit- und Standortberechtigungen besitzen, bevor ein Workout gestartet wird.

## Permissions Required
- `HKWorkoutType.workoutType()`
- `HKQuantityTypeIdentifier.heartRate`
- `HKQuantityTypeIdentifier.distanceWalkingRunning`
- `HKQuantityTypeIdentifier.activeEnergyBurned`
- Optional: `HKSeriesType.workoutRoute` (nur wenn GPS aufgezeichnet wird)

## Flow Steps
1. **Permission Prompt Trigger**
   - Beim ersten Start der Workout-Funktion zeigt die App einen erklärenden Screen (warum Daten benötigt werden).
   - Nutzer:in wählt „Weiter“ → HealthKit-Dialog erscheint.
2. **HealthKit Request**
   - `HKHealthStore().requestAuthorization(toShare: [HKWorkoutType], read: [heartRate, distance, energy, route])`
   - Auf watchOS separat anfordern; watchOS UI bestätigt Zugriff.
3. **Validation**
   - Prüfe `HKHealthStore().authorizationStatus(for:)` für jede Kategorie.
   - Falls abgelehnt → zeige Anweisungen, wie in Einstellungen aktiviert werden kann.
4. **Location Permissions (optional)**
   - Falls GPS-Route erforderlich: `CLLocationManager` „While In Use“ auf iPhone, `WorkoutRoute`-Capability auf Watch.
5. **Sync Confirmation**
   - Nach erfolgreicher Autorisierung speichert `SyncState`, dass Berechtigungen vorhanden sind.
   - Quickstart-Checkliste dokumentiert manuelle Prüfung jedes Dialogs.

## Error Handling
- Fehlende Berechtigung → Action Sheet mit Link zu Einstellungen.
- HealthKit nicht verfügbar → Nutzerinfo und Abbruch des Workouts.
- Watch ohne Berechtigung → iPhone fordert auf, App auf Watch zu öffnen und Freigabe zu bestätigen.
