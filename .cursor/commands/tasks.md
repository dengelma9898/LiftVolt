---
description: Generate an actionable, dependency-ordered tasks.md for the feature based on available design artifacts.
---

The user input to you can be provided directly by the agent or as a command argument - you **MUST** consider it before proceeding with the prompt (if not empty).

User input:

$ARGUMENTS

1. Run `.specify/scripts/bash/check-prerequisites.sh --json` from repo root and parse FEATURE_DIR and AVAILABLE_DOCS list. All paths must be absolute.
2. Load and analyze available design documents:
   - Always read plan.md for tech stack, libraries und manuelle Prüfpfade
   - IF EXISTS: Read data-model.md for entities
   - IF EXISTS: Read contracts/ for API endpoints und `.http`-Anforderungen
   - IF EXISTS: Read research.md for technical decisions
   - IF EXISTS: Read quickstart.md für dokumentierte Checklisten

   Note: Not all projects have all documents. For example:
   - CLI tools might not have contracts/
   - Simple libraries might not need data-model.md
   - Generate tasks based on what's available

3. Generate tasks following the template:
   - Use `.specify/templates/tasks-template.md` as the base
   - Replace example tasks with actual tasks based on:
     * **Setup**: Projektinit, dependencies, linting
     * **Core**: Modelle, Services, UI-Flows
     * **Integration**: HealthKit/WorkoutKit, Persistenz, Logging
     * **Manual Validation [P]**: `.http`-Flows, Checklisten, UI-Abnahmen
     * **Polish**: Performance, Dokumentation

4. Task generation rules:
   - Jede Vertrags-/API-Datei → `.http`-Validierungsschritt [P]
   - Jede Entität im data-model → Implementierungsaufgabe [P]
   - Jeder Endpunkt → Implementierungsaufgabe (nicht parallel bei geteilten Dateien)
   - Jede User Story → manuelle End-to-End-Checkliste [P]
   - Unterschiedliche Dateien = [P] möglich
   - Gleiche Datei = sequentiell

5. Order tasks by dependencies:
   - Setup vor Implementierung
   - Core vor Integration
   - Manuelle Validierung nach Implementierung/Integration
   - Dokumentation/Polish zum Schluss

6. Include parallel execution examples:
   - Group [P] Aufgaben für unabhängige `.http`- oder Dokumentationsschritte
   - Show actual Task agent commands

7. Create FEATURE_DIR/tasks.md with:
   - Correct feature name from implementation plan
   - Numbered tasks (T001, T002, etc.)
   - Clear file paths for each task
   - Hinweise auf manuelle Prüfbögen, `.http`-Dateien und Artefakte
   - Parallel execution guidance

Context for task generation: $ARGUMENTS

The tasks.md should be immediately executable - each task must be specific enough that an LLM can complete it without additional context.
