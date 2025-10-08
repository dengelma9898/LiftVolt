# Research: Voice Summary je Kilometer (native)

## Decisions
- Decision: Kilometersegment-Erkennung über bestehende Distanz-Metrik (HealthKit/WorkoutKit) mit Schwellwert `floor(totalDistanceKm) > lastAnnouncedKm`.
  - Rationale: Minimal-invasiv, nutzt vorhandene Builder-/ViewModel-Logik; robust gegen GPS-Jitter.
  - Alternatives considered: Distance Anchors/BackgroundTasks; komplexer, kein Mehrwert.

- Decision: TTS mit AVFoundation `AVSpeechSynthesizer` auf iOS und watchOS; Fallback Haptik, wenn Audio deaktiviert.
  - Rationale: Vollständig on-device, kein Internet, native Stimmsprachen; erfüllt Edge-Case „lautlos“ über Haptik.
  - Alternatives considered: Siri/Shortcuts, Remote Push; unnötig komplex, nicht offline, keine Priorisierungsgarantie.

- Decision: Priorisierung Watch > iPhone. iPhone-Benachrichtigungen werden nur ausgelöst, wenn keine Watch verfügbar ist (kein paralleler Fallback).
  - Rationale: Watch ist Primärgerät während Workouts; vermeidet Doppelmeldungen.
  - Alternatives considered: Parallele Ausspielung oder Fallback mit Zustellbestätigung; führt zu Doppelmeldungen/Komplexität.

- Decision: Rate Limiting und Deduplizierung: 1 Meldung pro Kilometer; Mindestabstand 3 s zwischen registrierten Segmenten.
  - Rationale: Verhindert Doppelmeldungen bei GPS-Schwankungen, besonders im Intervalltraining.
  - Alternatives considered: Kein Limit; führt zu Spam.

- Decision: Persistenz der Segmentmetriken in Core Data (neue Entität `WorkoutSegment` je Kilometer).
  - Rationale: Bestehende Core-Data-Infra vorhanden; erleichtert Historien- und Detailansichten.
  - Alternatives considered: Nur In-Memory; Verlust nach App-Neustart.

- Decision: Nutzerpräferenzen in AppStorage/UserDefaults (`NotificationPreferences` je Plattform) mit Defaults: Watch=an, iPhone=an, Voice=an.
  - Rationale: Schnelle, robuste Speicherung; entspricht Spez-Defaults.
  - Alternatives considered: Core Data; Overkill für einfache Switches.

## Key Implementation Notes
- Segmentabschluss-Auslöser: onDistanceUpdate → prüfe `kilometerIndex = Int(totalDistanceMeters / 1000)`; wenn `kilometerIndex > lastAnnouncedIndex` → berechne Durchschnittswerte des letzten Segments und triggert Meldung/TTS.
- Watch zuerst: lokale `UNUserNotificationCenter` Benachrichtigung + Haptic; TTS über `AVSpeechSynthesizer` sofern erlaubt.
- iPhone: Nur wenn keine Watch verfügbar ist; identischer Inhalt/Textbausteine.
- Textbausteine: Lokalisierte Strings (de/en) mit standardisierter Reihenfolge: „Kilometer {n}. Pace {mm:ss}/km. Herzfrequenz {bpm}. Zeit {mm:ss}.“
- Offline: vollständig lokal; keine Netzabhängigkeit.
- Sicherheit/Datenschutz: Keine externen Übertragungen; Logging ohne Gesundheitsdaten.

## Open Points (resolved)
- watchOS TTS: AVSpeechSynthesizer ist verfügbar; Fallback Haptik bleibt Pflicht bei Lautlos/Voice off.
- UI-Anpassungen watchOS: Nutzung von Liquid Glass `.glassEffect()` und `.buttonStyle(.glass)` in bestehenden Views, sofern UI ergänzt wird.

## References
- Apple HIG (iOS/watchOS)
- HealthKit/WorkoutKit Doku (Segmentberechnung)
- AVFoundation TTS Leitfaden
