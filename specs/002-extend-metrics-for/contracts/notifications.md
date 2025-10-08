# Contract: Lokale Benachrichtigung je Kilometer

Identifier: `workout.{workoutId}.km.{segmentIndex}`

Payload (UserInfo):
- workoutId: UUID
- segmentIndex: Int
- avgPace: Double (s/km)
- avgHeartRate: Double (bpm)
- duration: Double (s)
- distance: Double (m)

Title (lokalisiert):
- de: "Kilometer {n}"
- en: "Kilometer {n}"

Body (lokalisiert):
- de: "Pace {mm:ss}/km · HF {bpm} · Zeit {mm:ss}"
- en: "Pace {mm:ss}/km · HR {bpm} · Time {mm:ss}"

Dedup:
- Gleicher Identifier ersetzt bestehende Meldung.

Priority:
- watchOS: auslösen, wenn verfügbar (inkl. Haptik gemäß System)
- iOS: nur auslösen, wenn keine Watch verfügbar ist (Gerätevibration gemäß iOS-Systemeinstellungen)
