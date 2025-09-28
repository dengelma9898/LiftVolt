# Tasks: [FEATURE NAME]

**Input**: Design documents from `/specs/[###-feature-name]/`
**Prerequisites**: plan.md (required), research.md, data-model.md, contracts/

## Execution Flow (main)
```
1. Load plan.md from feature directory
   → If not found: ERROR "No implementation plan found"
   → Extract: tech stack, libraries, structure
2. Load optional design documents:
   → data-model.md: Extract entities → model tasks
   → contracts/: Jede Ressource → manuelle `.http`-Validierung
   → research.md: Extract decisions → setup tasks
3. Generate tasks by category:
   → Setup: project init, dependencies, linting
   → Core: models, services, CLI commands
   → Integration: DB, middleware, logging
   → Manual Validation: `.http`-Flows, UI-Checklisten, HealthKit-Berechtigungen
   → Polish: performance, docs
4. Apply task rules:
   → Different files = mark [P] for parallel
   → Same file = sequential (no [P])
   → Manual validation tasks follow nach Implementation
5. Number tasks sequentially (T001, T002...)
6. Generate dependency graph
7. Create parallel execution examples
8. Validate task completeness:
   → Alle Verträge besitzen dokumentierte `.http`-Flows?
   → All entities have models?
   → All endpoints implemented?
9. Return: SUCCESS (tasks ready for execution)
```

## Format: `[ID] [P?] Description`
- **[P]**: Can run in parallel (different files, no dependencies)
- Include exact file paths in descriptions

## Path Conventions
- **Single project**: `src/`, `http/`, `docs/manual-checks/`
- **Web app**: `backend/src/`, `frontend/src/`, jeweils `http/` + `docs/manual-checks/`
- **Mobile**: `api/src/`, `ios/src/` or `android/src/`, ergänzt um `docs/manual-checks/`
- Paths shown below assume single project - adjust based on plan.md structure

## Phase 3.1: Setup
- [ ] T001 Create project structure per implementation plan
- [ ] T002 Initialize [language] project with [framework] dependencies
- [ ] T003 [P] Configure linting and formatting tools

## Phase 3.2: Core Implementation
- [ ] T004 [P] User model in src/models/user.py
- [ ] T005 [P] UserService CRUD in src/services/user_service.py
- [ ] T006 [P] CLI --create-user in src/cli/user_commands.py
- [ ] T007 POST /api/users endpoint
- [ ] T008 GET /api/users/{id} endpoint
- [ ] T009 Input validation
- [ ] T010 Error handling and logging

## Phase 3.3: Integration
- [ ] T011 Connect UserService to DB
- [ ] T012 Auth middleware
- [ ] T013 Request/response logging
- [ ] T014 CORS and security headers

## Phase 3.4: Manual Validation & Nachweise
- [ ] T015 Aktualisiere `.http`-Flows für POST /api/users in http/users.http
- [ ] T016 Dokumentiere End-to-End-Checkliste in docs/manual-checks/workouts.md
- [ ] T017 Führe UI-Live-Tracking-Checkliste durch und protokolliere Ergebnisse
- [ ] T018 Prüfe HealthKit-Berechtigungen manuell und dokumentiere Screenshots

## Phase 3.5: Polish
- [ ] T019 Performancebeobachtung (FPS/Energie) dokumentieren
- [ ] T020 [P] Update docs/api.md
- [ ] T021 Aufräumen, Duplikate entfernen
- [ ] T022 Release-Notizen inkl. Prüfergebnissen

## Dependencies
- Core-Implementierung (T004-T010) vor Integration (T011-T014)
- Integration vor manueller Validierung (T015-T018)
- Manuelle Validierung vor Polish (T019-T022)

## Parallel Example
```
# Parallel ausführbar nach Implementierung:
Task: "Aktualisiere `.http`-Flows für POST /api/users in http/users.http"
Task: "Dokumentiere End-to-End-Checkliste in docs/manual-checks/workouts.md"
```

## Notes
- [P] tasks = different files, no dependencies
- Manuelle Checklisten müssen vollständig ausgefüllt sein
- Commit nach abgeschlossenen Prüfschritten inkl. Artefaktnachweis
- Avoid: vague tasks, same file conflicts

## Task Generation Rules
*Applied during main() execution*

1. **From Contracts**:
   - Jede API-Ressource → `.http`-Prüfschritt [P]
   - Jede Schnittstelle → Implementierungsaufgabe
   
2. **From Data Model**:
   - Each entity → model creation task [P]
   - Relationships → service layer tasks
   
3. **From User Stories**:
   - Jede Story → manuelle End-to-End-Prüfung [P]
   - Quickstart-Szenarien → dokumentierte Checklisten

4. **Ordering**:
   - Setup → Core → Integration → Manual Validation → Polish
   - Dependencies block parallel execution

## Validation Checklist
*GATE: Checked by main() before returning*

- [ ] Alle Verträge besitzen dokumentierte `.http`-Prüfschritte
- [ ] Alle Entitäten haben Implementierungsaufgaben
- [ ] Alle manuellen Validierungen sind ausgeführt und dokumentiert
- [ ] Parallel tasks truly independent
- [ ] Each task specifies exact file path
- [ ] No task modifies same file as another [P] task