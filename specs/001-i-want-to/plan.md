
# Implementation Plan: Fitness-Workout-Tracking

**Branch**: `001-i-want-to` | **Date**: 2025-09-28 | **Spec**: `/specs/001-i-want-to/spec.md`
**Input**: Feature specification from `/specs/001-i-want-to/spec.md`

## Execution Flow (/plan command scope)
```
1. Load feature spec from Input path
2. Fill Technical Context (scan for NEEDS CLARIFICATION)
3. Fill the Constitution Check section based on the constitution document
4. Evaluate Constitution Check section below → PASS
5. Execute Phase 0 → research.md
6. Execute Phase 1 → contracts, data-model.md, quickstart.md, cursor.md
7. Re-evaluate Constitution Check section → PASS
8. Plan Phase 2 → Describe task generation approach
9. STOP - Ready for /tasks command
```

## Summary
Die neue Workout-Funktion bietet auf iOS und watchOS native Start-, Tracking- und Abschlussflüsse für Laufen, Radfahren und Wandern. Sie synchronisiert Zustände deterministisch, priorisiert Eingaben der Apple Watch und stellt Echtzeitmetriken inkl. Zusammenfassung pro Kilometer bereit. Der technische Fokus liegt auf HealthKit-/WorkoutKit-Integration, SwiftUI-Standardlayouts und manuellen Prüfpfaden gemäß Apple-Designvorgaben.

## Technical Context
**Language/Version**: Swift 6 (iOS 18, watchOS 11)
**Primary Dependencies**: SwiftUI, HealthKit, WorkoutKit, ActivityKit (falls Live-Anzeigen erforderlich)
**Storage**: Lokale Persistenz (z. B. Core Data oder AppStorage) für Workout-Historie; genaue Wahl in Phase 0
**Manuelle Validierung**: Quickstart-Checklisten für Start/Pause/Stop/Synchronisation, `.http` nicht benötigt (keine externen APIs)
**Target Platform**: iOS 18+, watchOS 11+, Apple Watch als Primärgerät während Workouts
**Project Type**: Mobile (gemeinsame iOS/watchOS-Codebasis)
**Performance Goals**: 60 fps UI auf iPhone, 30 fps auf Apple Watch; Latenz < 1 Sekunde bei Statuswechseln
**Constraints**: Nur native SwiftUI-Komponenten, Apple-HIG-konforme Gestaltung; deterministische Synchronisation, keine Custom-Layouts
**Scale/Scope**: 3 Aktivitätstypen, synchrone Doppelfluss-Nutzung (iOS + watchOS), Fokus auf Einzelnutzer-Sessions

## Constitution Check
- HealthKit-/WorkoutKit-Zugriffe nur nach expliziter Zustimmung → UI muss Berechtigungsdialoge begründen
- Herzfrequenz-, Distanz-, Pace-Anzeige als Pflichtmetriken → erfüllt durch Featureumfang
- SwiftUI-Best-Practices ohne Custom Layouts, aktuelle SDKs (iOS 18/watchOS 11, Swift 6) → eingeplant
- Plattformparität: Start/Stop auf beiden Geräten, deterministische Konfliktauflösung → Anforderungen FR-008 bis FR-012 decken dies ab
- Operative Absicherungen: Manuelle Checklisten statt automatisierter Tests, XcodeMCP-Buildpflicht → Quickstart-Dokument und Checklisten in Phase 1
→ Ergebnis: PASS (keine Verstöße, keine Komplexitätsausnahme nötig)

## Project Structure

### Documentation (this feature)
```
specs/001-i-want-to/
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/
└── tasks.md (via /tasks)
```

### Source Code (repository root)
```
ios/
├── Shared/
│   ├── Models/
│   ├── Services/
│   └── Sync/
├── iOSApp/
│   ├── Features/Workout/
│   └── UI/
└── WatchApp/
    ├── Features/Workout/
    └── UI/

docs/manual-checks/
└── workouts/
```

**Structure Decision**: Mobile Dual-Target Setup (`ios/` Verzeichnis mit gemeinsamen Modulen, getrennte UI-Targets für iOSApp und WatchApp; Dokumentation der manuellen Prüfungen unter `docs/manual-checks/workouts/`).

## Phase 0: Outline & Research
Geplantes Vorgehen:
- Unklarheiten: Konkrete Persistenzstrategie (Core Data vs. AppStorage), genaue HealthKit-Permission-Flows, ActivityKit-Einsatz für Live Updates.
- Rechercheaufgaben:
  - „Best Practices WorkoutKit + HealthKit Synchronisation iOS/watchOS (Apple Docs 2025+)“
  - „Persistenzoption für Workout-Zusammenfassungen in SwiftUI-Multi-Target-Projekten“
  - „Dynamic Type & Apple Design Language für Fitness-Apps 2025 HIG“
- Konsolidierung in `research.md` mit Entscheidungen, Begründungen und Alternativen.
→ Output: `/specs/001-i-want-to/research.md`

## Phase 1: Design & Contracts
Vorgehensweisen:
1. **data-model.md**
   - Entitäten: `WorkoutSession`, `WorkoutMetric`, `SyncState`
   - Attribute pro Entität (Start-/Endzeit, Status, Aktivitätstyp, Segmentmetriken, Quelle des Befehls)
   - Zustandsdiagramm für Start → Pause → Fortsetzen → Stop inkl. Gerätelogik
2. **contracts/**
   - Keine externen APIs; stattdessen Contract-Dokumentation für interne Services:
     - `WorkoutCoordinatorContract.md` (Schnittstelle zwischen iOS- und watchOS-App)
     - `HealthKitAuthorizationFlow.md` (Schritte für Berechtigungsanforderungen)
     - `SyncConflictResolution.md` (Prioritätenlogik, Retry-Verhalten)
3. **quickstart.md**
   - Manuelle Testabläufe je User Story (Starten auf iPhone/Watch, Pausieren, Stoppen, Verbindungsabbruch, Resync)
   - Checklisten für HealthKit-Permissions und Datenschutzprüfung
   - Hinweis auf ActivityKit-Live-Status falls genutzt
4. `.http`-Dateien: nicht erforderlich (keine HTTP-Schnittstellen)
5. Agent-Update: `.specify/scripts/bash/update-agent-context.sh cursor` ausführen, neue Technologien (WorkoutKit, ActivityKit) ergänzen, unter 150 Zeilen halten.
→ Output: `/specs/001-i-want-to/data-model.md`, `/specs/001-i-want-to/contracts/*`, `/specs/001-i-want-to/quickstart.md`, aktualisierter `cursor.md` im Repo-Root.

## Phase 2: Task Planning Approach
- `/tasks` verwendet Ergebnisse aus research/data-model/contracts/quickstart.
- Aufgabenblöcke:
  - Vorbereitungen: HealthKit-Berechtigungen, Projektkonfiguration (Targets für iOS/watchOS, ActivityKit).
  - Implementierung: Datenmodelle, Services für Workout-Steuerung, UI-Flows (Home, Aktivitätsauswahl, Live-Tracking, Zusammenfassung), Synchronisationslogik.
  - Manuelle Validierung: Checklisten pro Story, Verbindungstests, Berechtigungs- und Datenschutznachweise.
  - Dokumentation: Aktualisierung `docs/manual-checks/workouts/`, evtl. interne Guidelines.
- Reihenfolge: 1) Foundations (Permissions & Services) → 2) Watch- und iOS-UI → 3) Synchronisation → 4) Zusammenfassung → 5) Manuelle Tests & Doku.
- Erwartete Ausgabe: 25–30 Aufgaben in `tasks.md`, mit Parallelisierungshinweisen für UI-Implementierung.

## Phase 3+: Future Implementation
- Phase 3: `/tasks` generiert Aufgaben.
- Phase 4: Umsetzung gemäß Tasks, Builds via XcodeMCP, SwiftUI-Prinzipien beachten.
- Phase 5: Manuelle Validierung per `quickstart.md`, Logging-Prüfung, HealthKit-Datenkontrolle.

## Complexity Tracking
Keine Abweichungen vom Verfassungspfad → Tabelle bleibt leer.

## Progress Tracking
- **Phase Status**:
- [x] Phase 0: Research complete (/plan command)
- [x] Phase 1: Design complete (/plan command)
- [x] Phase 2: Task planning complete (/plan command - describe approach only)
- [x] Phase 3: Tasks generated (/tasks command)
- [ ] Phase 4: Implementation complete
- [ ] Phase 5: Validation passed

**Gate Status**:
- [x] Initial Constitution Check: PASS
- [x] Post-Design Constitution Check: PASS
- [x] All NEEDS CLARIFICATION resolved
- [ ] Complexity deviations documented

---
*Based on Constitution v1.1.0 - See `/memory/constitution.md`*
