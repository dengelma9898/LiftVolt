# Tasks: Fitness-Workout-Tracking

**Input**: Design documents from `/Users/dengelma/develop/private/LiftVolt/specs/001-i-want-to/`
**Prerequisites**: plan.md (required), research.md, data-model.md, contracts/, quickstart.md
**Struktur-Hinweis**: Bestehende Ordnerstruktur unverändert lassen; Erweiterungen nur durch neue Dateien/Unterordner innerhalb der vorhandenen Struktur.

## Phase 3.1: Setup
- [X] T001 Ergänze die bestehende Projektstruktur nur innerhalb ihrer Ordner: Lege `Shared/`, `UI/` unter `LiftVolt/` sowie `UI/` unter `LiftVolt (Watch) Watch App/` an (keine bestehenden Dateien verschieben oder löschen) und bitte mich, die neuen Ordner in Xcode einzubinden.
- [X] T002 Ergänze HealthKit-, WorkoutKit- und App-Group-Capabilities durch neue Entitlement-Dateien `/Users/dengelma/develop/private/LiftVolt/LiftVolt/LiftVolt.entitlements` und `/Users/dengelma/develop/private/LiftVolt/LiftVolt (Watch) Watch App/LiftVolt_Watch.entitlements`, inklusive Zuordnung im Projekt (Xcode-Schritt durch dich).
- [X] T003 Aktualisiere `/Users/dengelma/develop/private/LiftVolt/LiftVolt/Persistence.swift`, um den gemeinsamen Core-Data-Container mit der App Group aus `research.md` zu initialisieren und die bisherigen Persistence-Hilfen zu migrieren.
- [X] T004 Trage in `/Users/dengelma/develop/private/LiftVolt/LiftVolt/Info.plist` und `/Users/dengelma/develop/private/LiftVolt/LiftVolt (Watch) Watch App/Info.plist` alle benötigten HealthKit-Usage-Strings, WorkoutKit-Anforderungen sowie Hintergrundmodi für WatchConnectivity ein (Info.plist-Zuordnung zu den Targets via Xcode durch dich).
- [X] T005 Führe `.specify/scripts/bash/update-agent-context.sh cursor` aus und aktualisiere `/Users/dengelma/develop/private/LiftVolt/cursor.md` mit WorkoutKit-, HealthKit- und Core-Data-Details aus `plan.md` und `research.md`.

## Phase 3.2: Core Implementation
- [X] T006 Pflege `/Users/dengelma/develop/private/LiftVolt/LiftVolt/LiftVolt.xcdatamodeld/LiftVolt.xcdatamodel/contents`, um die Entitäten `WorkoutSession`, `WorkoutMetric` und `SyncState` samt Relationen und Validierungsregeln aus `data-model.md` anzulegen.
- [X] T007 [P] Implementiere `/Users/dengelma/develop/private/LiftVolt/LiftVolt/Shared/Models/WorkoutSession.swift` mit `NSManagedObject`-Subclass, Domain-Mapping und Statusübergängen laut `data-model.md`.
- [X] T008 [P] Implementiere `/Users/dengelma/develop/private/LiftVolt/LiftVolt/Shared/Models/WorkoutMetric.swift` inklusive Validierungslogik für Segmentmetriken sowie Hilfsfunktionen für Pace- und Durchschnittsberechnungen.
- [X] T009 [P] Implementiere `/Users/dengelma/develop/private/LiftVolt/LiftVolt/Shared/Models/SyncState.swift` mit Codierung für Pending Actions und Konfliktindikatoren aus `SyncConflictResolution.md`.
- [X] T010 [P] Lege `/Users/dengelma/develop/private/LiftVolt/LiftVolt/Shared/Models/SyncEvent.swift` an, um die in `WorkoutCoordinatorContract.md` beschriebenen SyncEvents typensicher abzubilden.
- [X] T011 Implementiere `/Users/dengelma/develop/private/LiftVolt/LiftVolt/Shared/Services/HealthKitAuthorizationService.swift` nach `HealthKitAuthorizationFlow.md`, inklusive getrennter Anfragepfade für iOS und watchOS.
- [X] T012 Implementiere `/Users/dengelma/develop/private/LiftVolt/LiftVolt/Shared/Services/WorkoutCoordinator.swift` als zentrale Orchestrierung der Start-, Pause-, Fortsetzen- und Stop-Flows gemäß `WorkoutCoordinatorContract.md`.
- [X] T013 Implementiere `/Users/dengelma/develop/private/LiftVolt/LiftVolt/Shared/Sync/WorkoutSyncService.swift` für WatchConnectivity-Nachrichten, Replay und Prioritätslogik laut `SyncConflictResolution.md`.
- [X] T014 Implementiere `/Users/dengelma/develop/private/LiftVolt/LiftVolt/Shared/Services/WorkoutSummaryBuilder.swift`, das aus `WorkoutMetric`-Daten die Zusammenfassung und Kilometersegmente inklusive Durchschnittsherzfrequenz erzeugt.
- [X] T015 Implementiere `/Users/dengelma/develop/private/LiftVolt/LiftVolt/Shared/ViewModels/WorkoutSessionViewModel.swift`, das Coordinator-Events, HealthKit-Zugriff und Persistenz für beide Targets bündelt.
- [X] T016 Entwickle `/Users/dengelma/develop/private/LiftVolt/LiftVolt/UI/WorkoutHomeView.swift` als Startansicht mit Workout-CTA und Statusanzeige.
- [X] T017 Entwickle `/Users/dengelma/develop/private/LiftVolt/LiftVolt/UI/ActivitySelectionView.swift` zur Aktivitätswahl (Laufen, Radfahren, Wandern) inklusive Übergabe an den Coordinator.
- [X] T018 Entwickle `/Users/dengelma/develop/private/LiftVolt/LiftVolt/UI/ActiveWorkoutView.swift` mit Echtzeitmetriken Zeit, Distanz, Pace, Live-Herzfrequenz und Steuerbuttons.
- [X] T019 Entwickle `/Users/dengelma/develop/private/LiftVolt/LiftVolt/UI/StopConfirmationSheet.swift` mit Bestätigungslogik und Gerätetrennung laut `WorkoutCoordinatorContract.md`.
- [X] T020 Entwickle `/Users/dengelma/develop/private/LiftVolt/LiftVolt/UI/WorkoutSummaryView.swift` für Gesamt- und Kilometerwerte inkl. Durchschnittsherzfrequenz und Persistenzabruf.
- [X] T021 Entwickle `/Users/dengelma/develop/private/LiftVolt/LiftVolt/UI/WorkoutHistoryView.swift`, das abgeschlossene Sessions aus Core Data auflistet.
- [X] T022 Entwickle `/Users/dengelma/develop/private/LiftVolt/LiftVolt (Watch) Watch App/UI/WorkoutHomeView.swift` analog zur iOS-Startansicht mit Watch-optimiertem Layout.
- [X] T023 Entwickle `/Users/dengelma/develop/private/LiftVolt/LiftVolt (Watch) Watch App/UI/ActiveWorkoutView.swift` mit reduzierter Metrikanzeige, Live-Herzfrequenz und Prioritäts-Hinweisen.
- [X] T024 Entwickle `/Users/dengelma/develop/private/LiftVolt/LiftVolt (Watch) Watch App/UI/StopConfirmationView.swift` inklusive Szenario „Stop nur auf Watch zulässig".
- [X] T025 Entwickle `/Users/dengelma/develop/private/LiftVolt/LiftVolt (Watch) Watch App/UI/WorkoutSummaryView.swift` für kompakte Abschlussdarstellung.

## Phase 3.3: Integration
- [X] T026 Integriere `HealthKitAuthorizationService` in `/Users/dengelma/develop/private/LiftVolt/LiftVolt/LiftVoltApp.swift` und `/Users/dengelma/develop/private/LiftVolt/LiftVolt (Watch) Watch App/LiftVolt__Watch_App.swift`, inklusive UI-Flows vor Workout-Start.
- [X] T027 Verdrahte `WorkoutCoordinator` und `WorkoutSessionViewModel` in `/Users/dengelma/develop/private/LiftVolt/LiftVolt/UI/` und `/Users/dengelma/develop/private/LiftVolt/LiftVolt (Watch) Watch App/UI/`, sodass Befehle synchron beide Geräte erreichen.
- [X] T028 Binde `WorkoutSyncService` in `/Users/dengelma/develop/private/LiftVolt/LiftVolt/Shared/Sync/` an WatchConnectivity-APIs an und implementiere Konflikt-Reconcile-Routinen.
- [X] T029 Erstelle `/Users/dengelma/develop/private/LiftVolt/LiftVolt/Shared/Services/WorkoutHistoryStore.swift`, das Core-Data-Fetches für Historie und Zusammenfassung kapselt.
- [X] T030 Ergänze Datenschutzkonformes Logging in `/Users/dengelma/develop/private/LiftVolt/LiftVolt/Shared/Services/WorkoutCoordinator.swift` und verwandten Services, sodass nur Metadaten erfasst werden (siehe `research.md`).

## Phase 3.4: Manual Validation & Nachweise
- [ ] T031 [P] Dokumentiere einen `.http`-Validierungsflow für den Workout-Koordinator in `/Users/dengelma/develop/private/LiftVolt/http/workouts/workout-coordinator.http`, der Start/Pause/Stop-SyncEvents simuliert.
- [ ] T032 [P] Dokumentiere einen `.http`-Validierungsflow für HealthKit-Berechtigungen in `/Users/dengelma/develop/private/LiftVolt/http/workouts/healthkit-authorization.http`, inklusive erwarteter Status-Codes und Fehlerszenarien.
- [ ] T033 [P] Dokumentiere einen `.http`-Validierungsflow für Konfliktauflösung in `/Users/dengelma/develop/private/LiftVolt/http/workouts/sync-conflict.http`, der Prioritätsregeln der Watch abbildet.
- [ ] T034 [P] Führe Quickstart-Checkliste 1 (HealthKit & Berechtigungen) durch und protokolliere Ergebnisse in `/Users/dengelma/develop/private/LiftVolt/docs/manual-checks/workouts/healthkit-permissions.md`.
- [ ] T035 [P] Führe Quickstart-Checkliste 2 (Workout-Start auf iPhone) aus und dokumentiere Screenshots sowie erwartete SyncStates in `/Users/dengelma/develop/private/LiftVolt/docs/manual-checks/workouts/start-iphone.md`.
- [ ] T036 [P] Führe Quickstart-Checkliste 3 (Workout-Start auf Watch) aus und dokumentiere Hinweise zum Beenden in `/Users/dengelma/develop/private/LiftVolt/docs/manual-checks/workouts/start-watch.md`.
- [ ] T037 [P] Führe Quickstart-Checkliste 4 (Pause & Fortsetzen) aus und notiere Ergebnisse in `/Users/dengelma/develop/private/LiftVolt/docs/manual-checks/workouts/pause-resume.md`.
- [ ] T038 [P] Führe Quickstart-Checkliste 5 (Verbindungsverlust) aus und dokumentiere Nachsync-Status in `/Users/dengelma/develop/private/LiftVolt/docs/manual-checks/workouts/disconnect-recovery.md`.
- [ ] T039 [P] Führe Quickstart-Checkliste 6 (Zusammenfassung & Persistenz) aus und verifiziere Historie in `/Users/dengelma/develop/private/LiftVolt/docs/manual-checks/workouts/summary-persistence.md`.
- [ ] T040 [P] Dokumentiere die Primäre User Story aus `spec.md` als End-to-End-Abnahme inklusive Kilometerauswertung in `/Users/dengelma/develop/private/LiftVolt/docs/manual-checks/workouts/user-story-primary.md`.

## Phase 3.5: Polish
- [ ] T041 Erstelle `/Users/dengelma/develop/private/LiftVolt/docs/manual-checks/workouts/architecture-notes.md` mit Übersicht zu Services, Datenfluss und offenen Erweiterungen.
- [ ] T042 [P] Analysiere Performance (FPS, Latenz) und fixiere Ergebnisse in `/Users/dengelma/develop/private/LiftVolt/docs/manual-checks/workouts/performance-observations.md`.
- [ ] T043 [P] Führe ein Privacy-Log-Audit durch und dokumentiere in `/Users/dengelma/develop/private/LiftVolt/docs/manual-checks/workouts/privacy-audit.md`, dass keine sensiblen Werte ausgegeben werden.
- [x] T044 Dokumentiere GPS-Tracking und Companion-App-Hinweise in `/Users/dengelma/develop/private/LiftVolt/docs/manual-checks/workouts/gps-and-watch-app.md` inklusive Testprotokoll der iOS-ActiveWorkoutView.

## Dependencies
- T001 → T002 → T003 → T004 → T005
- T006 vor T007–T010
- T007–T010 (parallel möglich) → T011 → T012 → T013 → T014 → T015
- T015 → T016–T025 (UI-Aufgaben nach ViewModel)
- T026–T030 benötigen abgeschlossene Core- und UI-Implementierung (T012–T025)
- T031–T040 erst nach Integration (T026–T030)
- Polish-Aufgaben (T041–T043) nach erfolgreicher manueller Validierung

## Parallel Execution Example
- Nach Abschluss von T030 können unabhängige Nachweise parallel laufen:
  - `cursor task run --id T031`
  - `cursor task run --id T034`
  - `cursor task run --id T042`

