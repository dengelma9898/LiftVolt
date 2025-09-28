<!-- Sync Impact Report
- Version change: 1.0.0 → 1.1.0
- Modified principles:
  • V. Test- und Compliance-Gates → V. Operative Absicherungen
- Added sections: keine
- Removed sections: keine
- Templates requiring updates:
  ⚠ .specify/templates/plan-template.md
  ⚠ .specify/templates/spec-template.md
  ⚠ .specify/templates/tasks-template.md
  ⚠ .cursor/commands/analyze.md
  ⚠ .cursor/commands/clarify.md
  ⚠ .cursor/commands/constitution.md
  ⚠ .cursor/commands/implement.md
  ⚠ .cursor/commands/plan.md
  ⚠ .cursor/commands/specify.md
  ⚠ .cursor/commands/tasks.md
- Follow-up TODOs:
  • TODO(Templates): „keine Tests erforderlich“ in Plan/Spec/Tasks/Commands verankern
-->
# LiftVolt Constitution

## Core Principles

### I. Gesundheitsdaten verantwortungsvoll einsetzen
- Alle Zugriffe auf HealthKit und WorkoutKit erfolgen ausschließlich nach expliziter Nutzerzustimmung.
- Daten werden nur für ausgewiesene Trainingsfunktionen erhoben und lokal verarbeitet; externe Übertragung ist untersagt.
- Jede Verarbeitung von Herzfrequenz-, Standort-, Kalorien- oder Distanzdaten MUSS in manuellen Reviews verifiziert werden.
- Berechtigungen werden granular angefragt und im UI begründet.

**Rationale**: Workout-Apps arbeiten mit besonders sensiblen Gesundheitsdaten; verantwortungsvolle Nutzung schützt Nutzer:innen und erfüllt regulatorische Vorgaben.

### II. Workout- und Trainingsfokus bewahren
- Feature-Entscheidungen priorisieren Outdoor- und Indoor-Trainingserlebnisse (z. B. Laufen, Radfahren, Krafttraining).
- Herzfrequenz-, Distanz-, Standort- und Kalorienmetriken sind Pflichtbestandteil jeder Aktivität.
- UI-Flows müssen Trainingsstart, Live-Tracking und Abschlusszusammenfassungen abdecken.
- Erweiterungen ohne klaren Trainingsbezug sind zu verwerfen oder separat zu begründen.

**Rationale**: Das Produkt differenziert sich über präzises Workout-Tracking. Fokus verhindert Feature-Creep.

### III. SwiftUI-Best Practices ohne Custom Layouts
- Oberflächen werden ausschließlich mit nativen SwiftUI-Layouts (Stacks, Grids, NavigationSplitView, etc.) gestaltet; eigene Layout-Container sind untersagt.
- Aktuelle Apple SDK-Versionen (mindestens iOS 18, watchOS 11, Swift 6) sind Standard.
- State-Management verwendet `@Observable`, `@State`, `@StateObject`, `@Environment` oder `@EnvironmentObject`; globale Singletons sind untersagt.
- Asynchrone Datenflüsse nutzen Concurrency (`async/await`) und `TimelineView`/`LiveActivity` für Echtzeit-Anzeigen.

**Rationale**: Konforme SwiftUI-Muster sichern Wartbarkeit, Plattformintegration und Barrierefreiheit.

### IV. Geteilte Plattformidentität (iOS & watchOS)
- Funktionsparität zwischen iOS- und watchOS-App ist Pflicht, sofern Hardwarefunktionen nicht entgegenstehen.
- Gemeinsame Logik wird in geteilten Modulen oder Packages organisiert; UI bleibt plattformspezifisch.
- Watch-App ist primärer Begleiter für Live-Workouts; iOS-App dient Planung, Auswertung und Verwaltung.
- Daten-Synchronisation zwischen Geräten MUSS deterministisch sein und Konflikte automatisch auflösen.

**Rationale**: Ein konsistentes Erlebnis auf beiden Geräten erhöht Nutzerbindung und minimiert Fragmentierung.

### V. Operative Absicherungen ohne automatisierte Tests
- Automatisierte Tests sind nicht erforderlich; stattdessen MUSS jede Änderung eine strukturierte manuelle Testcheckliste durchlaufen.
- Checklisten dokumentieren HealthKit-Berechtigungen, Workout-Start, Live-Tracking, Abschlusszusammenfassung und Datenpersistenz.
- Build-Validierung erfolgt ausschließlich via XcodeMCP für alle Targets (iOS, watchOS).
- Jede Änderung an Metriken oder Synchronisation MUSS in einer `.http`- oder Markdown-Testnotiz manuell verifiziert werden.

**Rationale**: Ressourcen werden auf schnelle Iteration gelegt; definierte manuelle Prüfpfade sichern dennoch Trainingsqualität und Datenschutz.

## Produktleitplanken
- Zielgruppe: Fitnessbewusste Nutzer:innen, die präzise Trainingsdatenerfassung auf iPhone und Apple Watch wünschen.
- Plattformen: iOS 18+, watchOS 11+; Unterstützung für Apple Health-Datentypen (Herzfrequenz, Energie, Distanz, Trainingsroute).
- Datenspeicherung: Primär lokal (Core Data oder AppStorage). Cloud-Sync nur nach explizitem Nutzer-Opt-in und DSGVO-konformer Dokumentation.
- Barrierefreiheit: Alle Screens müssen Dynamic Type, VoiceOver-Beschriftungen und Kontrastanforderungen erfüllen.
- Performance: Live-Tracking MUSS 60 fps UI-Updates auf iPhone und 30 fps auf Apple Watch halten; Hintergrundverarbeitung MUSS energiesparend sein.

## Arbeitsweise
- Architektur: Klare Trennung zwischen Datenzugriff (HealthKit/WorkoutKit), Domänenlogik und Präsentationsschicht. Verwende Protokolle und Test-Doubles zur Entkopplung, wo sinnvoll für manuelle Prüfungen.
- Projektstruktur: Wir arbeiten im Repository (CLI/Editor), verändern die bestehende Ordnerstruktur jedoch nicht. Neue Dateien oder Unterordner werden ausschließlich innerhalb der vorhandenen Struktur ergänzt (keine Verschiebungen/Löschungen bestehender Ordner). Die Datei `LiftVolt.xcodeproj/project.pbxproj` wird nie manuell editiert; Anpassungen daran erfolgen, falls nötig, ausschließlich durch dich in Xcode.
- Entwicklungsprozess: Feature-Branches folgen dem `/specify → /plan → /tasks → /implement`-Workflow mit manuellen Testchecklisten als verpflichtendem Abschluss.
- Dokumentation: Jede neue Funktion dokumentiert Metrikdefinition, HealthKit-Berechtigungen, Nutzerfluss und die zugehörige manuelle Prüfsequenz in `docs/` oder projektspezifischen Ordnern.
- Sicherheit & Datenschutz: Führe regelmäßige Audits für Berechtigungen durch; Logging darf keine Gesundheitsdaten enthalten.
- Monitoring: Nutze Apple MetricKit oder Alternativen zur Nachverfolgung von Abstürzen und Performance.

## Governance
- Die Verfassung ist bindend für alle Artefakte (Specs, Pläne, Tasks, Implementierungen). Abweichungen sind schriftlich zu genehmigen.
- Amendments: Änderungen bedürfen Review durch Projektverantwortliche und müssen im Repo dokumentiert werden.
- Versionierung: Semantic Versioning (MAJOR.MINOR.PATCH). MAJOR bei Prinzipänderungen, MINOR bei neuen Leitplanken, PATCH bei Klarstellungen.
- Compliance Review: Vor jedem Release erfolgt ein Check auf Prinzip-Erfüllung (Datenzugriff, manuelle Prüfpfade, Plattformparität, SwiftUI-Standards).
- Tooling: Builds werden mit XcodeMCP durchgeführt; `.http`- oder Markdown-Checklisten dienen als verbindliche Nachweise für manuelle Tests.

**Version**: 1.1.0 | **Ratified**: 2025-09-28 | **Last Amended**: 2025-09-28