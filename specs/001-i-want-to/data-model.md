# Data Model: Fitness-Workout-Tracking

## Entities

### WorkoutSession
- **Purpose**: Repräsentiert eine laufende oder abgeschlossene Trainingseinheit.
- **Attributes**:
  - `id` (UUID) – eindeutige Sitzung
  - `activityType` (enum: running, cycling, hiking)
  - `startDate` (Date)
  - `endDate` (Date?)
  - `status` (enum: planned, active, paused, completed, cancelled)
  - `originDevice` (enum: watch, phone)
  - `lastControlDevice` (enum: watch, phone)
  - `healthKitIdentifier` (String) – Referenz auf HKWorkout
  - `totalDistance` (Measurement<UnitLength>)
  - `totalDuration` (TimeInterval)
  - `averagePace` (Measurement<UnitSpeed>)
- `liveHeartRate` (Double?) – aktuelle Herzfrequenz während aktiver oder pausierter Sessions
- `averageHeartRate` (Double?) – nur gesetzt, wenn `status = completed`
  - `caloriesBurned` (Measurement<UnitEnergy>?)
- **Relationships**:
  - 1 → n zu `WorkoutMetric` (Kilometersegmente)
  - 1 → 1 zu `SyncState`
- **Validation Rules**:
  - `endDate` >= `startDate`
  - `originDevice` bestimmt, welches Gerät den Workout beenden darf (Watch wenn origin=watch)
- `status` Übergänge gemäß Zustandsdiagramm (siehe unten)
- `liveHeartRate` muss bei `status = completed` zurückgesetzt werden (Wert wird in `averageHeartRate` übernommen)
- `averageHeartRate` darf nur für abgeschlossene Workouts gesetzt sein

### WorkoutMetric
- **Purpose**: Aggregierte Werte pro Kilometersegment.
- **Attributes**:
  - `id` (UUID)
  - `sessionId` (FK → WorkoutSession)
  - `segmentIndex` (Int, beginnt bei 1)
  - `distance` (Measurement<UnitLength>)
  - `duration` (TimeInterval)
  - `pace` (Measurement<UnitSpeed>)
  - `averageHeartRate` (Double?)
- **Validation Rules**:
  - `distance` innerhalb [0.5km, 1.5km] (Toleranz für GPS)
  - `segmentIndex` strikt aufsteigend

### SyncState
- **Purpose**: Snapshot der Synchronisation zwischen iOS und watchOS.
- **Attributes**:
  - `id` (UUID)
  - `sessionId` (FK → WorkoutSession)
  - `watchStatus` (enum: disconnected, connecting, synced, conflict)
  - `phoneStatus` (enum: inactive, synced, conflict)
  - `lastSyncDate` (Date)
  - `pendingActions` ([ActionType]) – z. B. stopRequest, resumeRequest
- **Validation Rules**:
  - `watchStatus` = conflict → `pendingActions` darf nicht leer sein
  - `lastSyncDate` innerhalb der letzten 5 Minuten bei aktivem Workout

## State Transitions
```
planned → active (Start) → paused (Pause) → active (Fortsetzen) → completed (Stop bestätigt)
planned → cancelled (Abbruch vor Start)
active → cancelled (Fehler / Berechtigungsentzug)
```
- Steuerbefehle dürfen nur vom `lastControlDevice` kommen; bei Konflikten setzt sich `watch` durch.

## Derived Data & Calculations
- `pace` = `duration` / `distance`
- `averageHeartRate` wird beim Abschluss aus allen `WorkoutMetric`-Segmenten berechnet
- Zusammenfassung berechnet aus `WorkoutMetric` + HealthKit-Rohdaten.
- Sync-Konflikte werden über Priorität Watch > Phone aufgelöst; nach Resync aktualisiert `lastControlDevice` den Zustand.

## Storage Notes
- Gemeinsamer Core-Data-Store via App Group für iOS und watchOS.
- Entities spiegeln HealthKit-Workoutdaten; `healthKitIdentifier` verknüpft native HKWorkout-Objekte.

## Open Considerations
- Optionale Erweiterung: Speicherung der GPS-Route in separater Entität (nicht Teil von Version 1).
- ActivityKit-Live-Daten erst bei zukünftiger Iteration.
