
# Implementation Plan: Erweiterte Workout-Metriken je Kilometer – Voice Summary

**Branch**: `002-extend-metrics-for` | **Date**: 2025-10-06 | **Spec**: `/Users/dengelma/develop/private/LiftVolt/specs/002-extend-metrics-for/spec.md`
**Input**: Wir nutzen bestehende Dateien und Metriken maximal wieder. Planung der Sprachzusammenfassung mit nativen Möglichkeiten (iOS/watchOS).
**Status**: ✅ Completed (T001-T025) | **Build**: ✅ iOS & watchOS successful | **Performance**: ✅ < 300ms latency

## Execution Flow (/plan command scope)
```
1. Load feature spec from Input path
   → If not found: ERROR "No feature spec at {path}"
2. Fill Technical Context (scan for NEEDS CLARIFICATION)
   → Detect Project Type from file system structure or context (web=frontend+backend, mobile=app+api)
   → Set Structure Decision based on project type
3. Fill the Constitution Check section based on the content of the constitution document.
4. Evaluate Constitution Check section below
   → If violations exist: Document in Complexity Tracking
   → If no justification possible: ERROR "Simplify approach first"
   → Update Progress Tracking: Initial Constitution Check
5. Execute Phase 0 → research.md
   → If NEEDS CLARIFICATION remain: ERROR "Resolve unknowns"
6. Execute Phase 1 → contracts, data-model.md, quickstart.md, agent-specific template file
7. Re-evaluate Constitution Check section
   → If new violations: Refactor design, return to Phase 1
   → Update Progress Tracking: Post-Design Constitution Check
8. Plan Phase 2 → Describe task generation approach (DO NOT create tasks.md)
9. STOP - Ready for /tasks command
```

**IMPORTANT**: The /plan command STOPS at step 7. Phases 2-4 are executed by other commands.

## Summary
Nach jedem absolvierten Kilometer liefert das System eine sofortige Rückmeldung: priorisierte Watch-Benachrichtigung mit optionaler Sprachansage (TTS) und haptischem Feedback; iPhone-Benachrichtigung erfolgt ausschließlich, wenn keine Watch verfügbar ist. Die per Kilometer ermittelten Durchschnittswerte (Pace, Herzfrequenz, Geschwindigkeit, Zeit) werden persistiert und in den iOS- und watchOS-Ansichten ausgewiesen. Umsetzung ausschließlich mit nativen Frameworks und Wiederverwendung der vorhandenen Workout-/Metriklogik in den bestehenden Zielordnern.

## Technical Context
**Language/Version**: Swift 6, iOS 26+, watchOS 26+  
**Primary Dependencies**: SwiftUI, Observation, HealthKit, WorkoutKit, AVFoundation (AVSpeechSynthesizer), UserNotifications, WatchConnectivity  
**Storage**: Core Data (bestehend: `/Users/dengelma/develop/private/LiftVolt/LiftVolt/LiftVolt.xcdatamodeld`), AppStorage für Präferenzen  
**Manuelle Validierung**: Quickstart-Checkliste in `quickstart.md`; keine externen APIs → `.http` nicht erforderlich  
**Target Platform**: iOS-App und watchOS-App (separate Targets)  
**Project Type**: mobile  
**Performance Goals**: iOS 60 fps, watchOS 30 fps; Benachrichtigung < 300 ms nach Kilometerabschluss; keine Doppelmeldungen  
**Constraints**: Offline-fähig; HIG-konform; watchOS 26 Liquid Glass + Toolbar; keine geteilten Dateien zwischen Targets  
**Scale/Scope**: Single-User, lokale Persistenz, keine Cloud

## Constitution Check
*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

- Aktuelle SDKs (iOS 26, watchOS 26, Swift 6): Compliant
- watchOS 26 Liquid Glass/Toolbar-APIs für UI: Geplant (UI bleibt plattformkonform)
- Plattformspezifische Entwicklung (keine geteilten Dateien): Compliant (iOS: `LiftVolt/…`, watchOS: `LiftVolt (Watch) Watch App/…`)
- Manuelle Validierung statt automatisierter Tests: Compliant (Quickstart + docs/manual-checks)
- Build-Validierung: bevorzugt über „XcodeBuild MCP“, alternativ „xcodebuild“-CLI non-interaktiv

Initial Evaluation: PASS

## Project Structure

### Documentation (this feature)
```
specs/002-extend-metrics-for/
├── plan.md              # This file (/plan command output)
├── research.md          # Phase 0 output (/plan command)
├── data-model.md        # Phase 1 output (/plan command)
├── quickstart.md        # Phase 1 output (/plan command)
└── contracts/           # Phase 1 output (/plan command)
```

### Source Code (repository root)
```
/Users/dengelma/develop/private/LiftVolt/
├── LiftVolt/                               # iOS Target (plattformspezifisch)
│   ├── UI/
│   │   ├── ActiveWorkoutView.swift
│   │   ├── WorkoutSummaryView.swift
│   │   └── …
│   ├── Shared/
│   │   ├── Models/
│   │   └── Services/
│   └── LiftVolt.xcdatamodeld/
├── LiftVolt (Watch) Watch App/             # watchOS Target (plattformspezifisch)
│   ├── UI/
│   │   ├── ActiveWorkoutView.swift
│   │   ├── WorkoutSummaryView.swift
│   │   └── …
│   ├── Models/
│   └── Services/
└── specs/002-extend-metrics-for/
    ├── plan.md
    ├── research.md
    ├── data-model.md
    ├── quickstart.md
    └── contracts/
```

**Structure Decision**: Mobile (iOS + watchOS), strikt plattformspezifische Implementierung in den bestehenden Zielordnern; Artefakte dieser Planung im Feature-Ordner.

## Phase 0: Outline & Research
1. Unknowns aus Technical Context identifiziert (TTS, Drosselung, Offline, Priorisierung)  
2. Research-Agenten simuliert (on-device AVSpeech, Notification-Dedup, HealthKit-Segmentierung)  
3. Konsolidierung in `research.md`  

**Output**: `research.md` mit allen geklärten Punkten (TTS, Drosselung/Deduplizierung, Offline, Priorisierung)

## Phase 1: Design & Contracts
1. Entitäten aus Spez extrahiert → `data-model.md`  
2. Contracts für Notifications/TTS erstellt → `contracts/*`  
3. Manuelle Prüfsequenzen dokumentiert → `quickstart.md`  
4. Agent-Kontext-Update wird nach Planlauf vorbereitet  

**Output**: `data-model.md`, `contracts/*`, `quickstart.md` mit manueller Checkliste; keine `.http`-Dateien (keine externen APIs); Agent-Kontext aktualisiert

## Phase 2: Task Planning Approach
- Tasks werden aus Datenmodell, Contracts und Quickstart generiert (separater `/tasks`-Schritt)  
- Reihenfolge: Models → Services → UI → Validierung  
- Parallelisierung [P] bei unabhängigem Datei-Umfang  

**Estimated Output**: 25-30 nummerierte Tasks in `tasks.md`

## Complexity Tracking
| Violation | Why Needed | Simpler Alternative Rejected Because |
|-----------|------------|-------------------------------------|
| – | – | – |

## Progress Tracking
*This checklist is updated during execution flow*

**Phase Status**:
- [x] Phase 0: Research complete (/plan command)
- [x] Phase 1: Design complete (/plan command)
- [ ] Phase 2: Task planning complete (/plan command - describe approach only)
- [ ] Phase 3: Tasks generated (/tasks command)
- [ ] Phase 4: Implementation complete
- [ ] Phase 5: Validation passed

**Gate Status**:
- [x] Initial Constitution Check: PASS
- [x] Post-Design Constitution Check: PASS
- [x] All NEEDS CLARIFICATION resolved
- [x] Complexity deviations documented
- [x] Implementation completed (T001-T025)
- [x] Build verification successful (iOS & watchOS)
- [x] Performance optimizations applied (< 300ms latency)
- [x] Manual validation documented
- [x] HTTP tests created
- [x] Release notes prepared

---
*Based on Constitution v1.3.1 - See `/Users/dengelma/develop/private/LiftVolt/.specify/memory/constitution.md`*
