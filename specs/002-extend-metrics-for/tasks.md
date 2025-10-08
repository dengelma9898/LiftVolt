# Tasks: Erweiterte Workout-Metriken je Kilometer – Voice Summary

**Branch**: `002-extend-metrics-for`
**Input**: Design-Dokumente aus `/Users/dengelma/develop/private/LiftVolt/specs/002-extend-metrics-for/`
**Prerequisites**: `plan.md` (erforderlich), `research.md`, `data-model.md`, `contracts/`, `quickstart.md`

## Ausführungsregeln
- Nutze aktuelle Plattformversionen: Swift 6, iOS 26+, watchOS 26+ (Rule 2)
- watchOS UI verwendet Liquid Glass/Toolbar-APIs (Rule 2/3)
- Strikt plattformspezifische Implementierung, keine geteilten Dateien (Rule 3)
- Jeder Implementierungs-Task ist erst abgeschlossen, wenn iOS- und watchOS-Build via „XcodeBuild MCP“ (bevorzugt) oder alternativ non-interaktiv via `xcodebuild` erfolgreich sind (Rule 1)

## Format: `[ID] [P?] Beschreibung`
- **[P]**: Parallel ausführbar (unabhängige Dateien, keine Reihenfolgeabhängigkeit)
- Jeder Task nennt exakte Dateipfade

---

## Phase 3.1: Setup
- [X] T001 Aktualisiere Info.plist-Flags für Observation Tracking
  - Pfade: 
    - `/Users/dengelma/develop/private/LiftVolt/LiftVolt/Info.plist`
    - `/Users/dengelma/develop/private/LiftVolt/LiftVolt (Watch) Watch App/Info.plist`
  - Ergänze/prüfe: `UIObservationTrackingEnabled = YES`, `NSObservationTrackingEnabled = YES`
- [X] T002 [P] Lokalisierte Strings für Voice Summary-Textbausteine ergänzen
  - Pfade: 
    - iOS: `/Users/dengelma/develop/private/LiftVolt/LiftVolt/Localization/de.lproj/Localizable.strings`, `/Users/dengelma/develop/private/LiftVolt/LiftVolt/Localization/en.lproj/Localizable.strings`
    - watchOS: `/Users/dengelma/develop/private/LiftVolt/LiftVolt (Watch) Watch App/Localization/de.lproj/Localizable.strings`, `/Users/dengelma/develop/private/LiftVolt/LiftVolt (Watch) Watch App/Localization/en.lproj/Localizable.strings`
  - Inhalte gemäß `contracts/voice-summary.md` und `contracts/notifications.md`
- [X] T003 [P] Preferences-Speicher vorbereiten (AppStorage Keys)
  - Pfade:
    - iOS: `/Users/dengelma/develop/private/LiftVolt/LiftVolt/Shared/Services/PreferencesService.swift` (neu)
    - watchOS: `/Users/dengelma/develop/private/LiftVolt/LiftVolt (Watch) Watch App/Services/PreferencesService.swift` (neu)
  - Keys: `watchNotificationsEnabled`, `iPhoneNotificationsEnabled`, `voiceSummaryEnabled`, `localeIdentifier`, `speechRate`, `hapticsEnabled`

## Phase 3.2: Core – Modelle & Services
- [X] T004 Core Data: WorkoutSegment-Entität hinzufügen (iOS)
  - Pfad: `/Users/dengelma/develop/private/LiftVolt/LiftVolt/LiftVolt.xcdatamodeld`
  - Felder gemäß `data-model.md` (`WorkoutSegment`)
- [X] T005 NSManagedObject-Klasse(n) für WorkoutSegment generieren
  - Pfade (neu):
    - `/Users/dengelma/develop/private/LiftVolt/LiftVolt/Shared/Models/WorkoutSegment+CoreDataClass.swift`
    - `/Users/dengelma/develop/private/LiftVolt/LiftVolt/Shared/Models/WorkoutSegment+CoreDataProperties.swift`
- [X] T006 [P] Kilometer-Segmentierungsservice implementieren (iOS)
  - Pfad (neu): `/Users/dengelma/develop/private/LiftVolt/LiftVolt/Shared/Services/KilometerSegmentService.swift`
  - Logik gemäß `research.md` (Indexbildung, einfache Deduplizierung)
- [X] T007 [P] Local Notification Service implementieren (iOS)
  - Pfad (neu): `/Users/dengelma/develop/private/LiftVolt/LiftVolt/Shared/Services/LocalNotificationService.swift`
  - UNUserNotificationCenter, Identifier gemäß `contracts/notifications.md`
- [X] T008 [P] Voice Summary Service implementieren (iOS)
  - Pfad (neu): `/Users/dengelma/develop/private/LiftVolt/LiftVolt/Shared/Services/VoiceSummaryService.swift`
  - AVSpeechSynthesizer, Locale/Rate gemäß `contracts/voice-summary.md`
- [X] T009 [P] Kilometer-Segmentierung integrieren (watchOS)
  - Pfad: `/Users/dengelma/develop/private/LiftVolt/LiftVolt (Watch) Watch App/ViewModels/WorkoutSessionViewModel.swift`
  - Trigger pro km, einfache Deduplizierung
- [X] T010 [P] Local Notification Service (watchOS)
  - Pfad (neu): `/Users/dengelma/develop/private/LiftVolt/LiftVolt (Watch) Watch App/Services/LocalNotificationService.swift`
  - Haptik + lokale Notification
- [X] T011 [P] Voice Summary Service (watchOS)
  - Pfad (neu): `/Users/dengelma/develop/private/LiftVolt/LiftVolt (Watch) Watch App/Services/VoiceSummaryService.swift`
  - AVSpeechSynthesizer mit Haptik-Fallback

## Phase 3.3: Integration – Persistenz & Sync
- [X] T012 Persistenz der Segmente (iOS) in Core Data
  - Pfade: `/Users/dengelma/develop/private/LiftVolt/LiftVolt/Shared/Services/WorkoutCoordinator.swift`
  - `handleKilometerSegmentEvent()` implementiert
- [X] T013 WatchConnectivity: Segment-Events von watchOS → iOS übertragen
  - Pfad (watchOS): `/Users/dengelma/develop/private/LiftVolt/LiftVolt (Watch) Watch App/Services/WatchSyncService.swift`
  - `sendKilometerSegment()` implementiert
- [X] T014 WatchConnectivity: iOS empfängt und persistiert Segment-Events
  - Pfad (iOS): `/Users/dengelma/develop/private/LiftVolt/LiftVolt/Shared/Sync/WorkoutSyncService.swift`
  - `kilometerSegment` Event-Handler ergänzt
- [X] T015 UI iOS: Segmentliste in Zusammenfassung anzeigen
  - Pfad: `/Users/dengelma/develop/private/LiftVolt/LiftVolt/UI/WorkoutSummaryView.swift`
  - Tabelle/Liste je km inkl. Pace, HF, Zeit
- [X] T016 UI watchOS: Liquid Glass & Toolbar-Pattern sicherstellen
  - Pfade: `/Users/dengelma/develop/private/LiftVolt/LiftVolt (Watch) Watch App/UI/ActiveWorkoutView.swift`, `/Users/dengelma/develop/private/LiftVolt/LiftVolt (Watch) Watch App/UI/WorkoutSummaryView.swift`
  - `.glassEffect()`, `GlassEffectContainer`, `.buttonStyle(.glass)`, `.toolbar {}`, `.sharedBackgroundVisibility()`
- [X] T017 iOS/Watch: Präferenzen in UI einbinden (Schalter für Watch/iPhone/Voice)
  - Pfade: 
    - iOS: geeigneter Settings-/Sheet-View unter `/Users/dengelma/develop/private/LiftVolt/LiftVolt/UI/`
    - watchOS: geeigneter Settings-Abschnitt unter `/Users/dengelma/develop/private/LiftVolt/LiftVolt (Watch) Watch App/UI/`

## Phase 3.4: Manuelle Validierung & Nachweise
- [X] T018 [P] Quickstart-Checkliste „Watch priorisiert" ausführen und dokumentieren
  - Pfad: `/Users/dengelma/develop/private/LiftVolt/specs/002-extend-metrics-for/quickstart.md`
  - Ergebnisdoku: `/Users/dengelma/develop/private/LiftVolt/docs/manual-checks/workouts/voice-summary-watch.md` (neu)
- [X] T019 [P] Test-Szenarien für Kilometer-Benachrichtigungen dokumentieren
  - Dokumentation: Manuelle Test-Checklisten in `docs/manual-checks/workouts/`
  - Tests gemäß `contracts/notifications.md` (Watch/iPhone, Rate-Limiting, Locale)
- [X] T020 [P] Test-Szenarien für Voice Summary dokumentieren
  - Dokumentation: Manuelle Test-Checklisten in `docs/manual-checks/workouts/`
  - Tests gemäß `contracts/voice-summary.md` (Watch/iPhone, Stimmen, Geschwindigkeit)
- [X] T021 [P] Dokumentation der manuellen Validierung aktualisieren
  - Pfad: `/Users/dengelma/develop/private/LiftVolt/docs/manual-checks/workouts/voice-summary-watch.md` (erweitert)
  - HTTP-Test-Ergebnisse, Troubleshooting, bekannte Probleme

## Phase 3.5: Build-Verifikation & Polish
- [X] T022 Build-Gate: iOS- und watchOS-Targets via „XcodeBuild MCP" (bevorzugt) oder non-interaktiv via `xcodebuild` erfolgreich bauen
  - Vorgehen: MCP-Tool verwenden; falls nicht verfügbar, `xcodebuild` als Fallback (kein Interaktivmodus)
  - Nachweis: Logs unter `/Users/dengelma/develop/private/LiftVolt/build-ios.log` aktualisieren
  - Gate: Erst danach nachgelagerte Tasks als abgeschlossen markieren (AGENTS.md/Rule 1)
- [X] T023 [P] Performance feinjustieren (Benachrichtigungs-Latenz < 300 ms, Energie)
  - Pfade: Services auf beiden Plattformen
  - Optimierungen: Task.detached für async ohne await, vorberechnete Strings, sofortige Trigger
- [X] T024 Dokumentation aktualisieren (Specs/Plan referenzieren, Ergebnisse verlinken)
  - Pfade: `/Users/dengelma/develop/private/LiftVolt/specs/002-extend-metrics-for/`
  - Aktualisiert: spec.md, plan.md mit Implementation-Status
- [X] T025 Release-Notizen inkl. Prüfergebnissen erstellen
  - Pfad: `/Users/dengelma/develop/private/LiftVolt/docs/RELEASE_NOTES.md`
  - Vollständige Release-Notizen mit Features, Tests, Performance-Metriken

## Abhängigkeiten
- Setup (T001–T003) vor Core (T004–T011)
- Core vor Integration (T012–T017)
- Integration vor Manueller Validierung (T018–T021)
- Build-Verifikation (T022) blockiert Abschlussmarkierung aller Implementierungs-Tasks
- Polish (T023–T025) zuletzt

## Parallelbeispiele
```
# Nach Abschluss Core:
- T007 (iOS Notification Service) [P]
- T010 (watchOS Notification Service) [P]
- T011 (watchOS Voice) [P]

# Während manueller Validierung:
- T018, T019, T021 alle [P]
```

## Hinweise
- Keine `.http`-Dateien erforderlich (keine externen APIs); manuelle Checklisten dienen als Nachweis
- Achte strikt auf plattformspezifische Dateien/Ordner (Rule 3)
- watchOS UI: Liquid Glass/Toolbar verpflichtend (Rule 2/3)
- Build-Gate strikt einhalten (Rule 1; „XcodeBuild MCP“ bevorzugt, `xcodebuild` als Fallback)
 - Core Data Codegen: Für neue Entitäten keine manuellen `+CoreDataClass.swift`/`+CoreDataProperties.swift` einchecken, wenn im Modell Codegen aktiv ist. Nutze stattdessen eine separate Extensions-Datei (z. B. `Shared/Models/WorkoutSegment.swift`) für Helfer/Formatierung. Hintergrund: vermeidet doppelte Code-Generierung und Build-Fehler ("Multiple commands produce …").
