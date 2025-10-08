# Data Model – Kilometersegmente & Präferenzen

## Entities

### WorkoutSegment (Core Data)
- workoutId: UUID (Index)
- segmentIndex: Int32 (Kilometer 1..n)
- startDate: Date
- endDate: Date
- duration: Double (Sekunden)
- distance: Double (Meter)
- avgPace: Double (Sekunden/km)
- avgHeartRate: Double (bpm)
- avgSpeed: Double (m/s)
- calories: Double? (kcal, optional)
- cadence: Double? (spm, optional)

Constraints/Validation:
- `segmentIndex >= 1`
- `distance ≈ 1000 ± epsilon` (GPS-Toleranz)
- `duration > 0`, `avgPace > 0`

Relationships:
- (optional) BelongsTo: Workout (falls bestehendes Modell vorhanden, sonst referenziert über `workoutId`)

### NotificationPreferences (AppStorage/UserDefaults)
- watchNotificationsEnabled: Bool (default true)
- iPhoneNotificationsEnabled: Bool (default true)
- voiceSummaryEnabled: Bool (default true)
- localeIdentifier: String? (default nil → System)
- speechRate: Float (0.4–0.6 empfohlen)
- hapticsEnabled: Bool (default true)

Validation:
- Sprache optional; fällt auf System zurück.

## Derivations & Mappings
- Pace-Berechnung: `duration / (distance/1000)` → s/km
- Geschwindigkeit: `distance / duration` → m/s
- Herzfrequenz: gleitender Durchschnitt über Segmentzeitfenster
- Persistenz: iOS und watchOS jeweils plattformspezifische Implementierung; keine geteilten Dateien.

## Migration Notes
- Neue Core-Data-Entität `WorkoutSegment` hinzufügen (iOS Target). watchOS kann eigene leichte Persistenz (z. B. File oder AppStorage) verwenden, sofern Core Data im Watch-Target nicht aktiv ist.
