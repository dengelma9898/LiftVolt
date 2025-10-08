<!-- Sync Impact Report
- Version change: 1.1.0 → 1.2.0
- Modified principles:
  • V. Operative Absicherungen: Build-Validierung erweitert um verpflichtende iOS/watchOS Build-Verifikation am Ende jeder Task-Implementierung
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
  • TODO(Templates): „keine Tests erforderlich" in Plan/Spec/Tasks/Commands verankern
  • TODO(Templates): Verpflichtende Build-Verifikation (iOS/watchOS) in Task-Implementierungs-Workflow integrieren
-->
# LiftVolt Constitution

## Core Principles

### I. Gesundheitsdaten verantwortungsvoll einsetzen
- Alle Zugriffe auf HealthKit und WorkoutKit erfolgen ausschließlich nach expliziter Nutzerzustimmung.
- WorkoutKit Workout-Scheduling erfolgt über `WorkoutScheduler.requestAuthorization()` anstatt veralteter Entitlements.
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

### III. SwiftUI-Best Practices und Human Interface Guidelines
- Oberflächen werden ausschließlich mit nativen SwiftUI-Layouts (Stacks, Grids, NavigationSplitView, etc.) gestaltet; eigene Layout-Container sind untersagt.
- Aktuelle Apple SDK-Versionen (mindestens iOS 26, watchOS 26, Swift 6) sind Standard.
- **watchOS 26 Liquid Glass APIs** sind verpflichtend: `.glassEffect()`, `GlassEffectContainer`, `.buttonStyle(.glass)`, `.toolbar` mit Glass-Hintergründen.
- **watchOS 26 Toolbar APIs** müssen verwendet werden: moderne `.toolbar { }` Syntax, `ToolbarItem`, `ToolbarItemGroup`, `.sharedBackgroundVisibility()`.
- State-Management verwendet `@Observable`, `@State`, `@StateObject`, `@Environment` oder `@EnvironmentObject`; globale Singletons sind untersagt.
- Asynchrone Datenflüsse nutzen Concurrency (`async/await`) und `TimelineView`/`LiveActivity` für Echtzeit-Anzeigen.
- **iOS Human Interface Guidelines (HIG)** sind verpflichtend für alle iOS-UI-Implementierungen.
- **watchOS Human Interface Guidelines** sind verpflichtend für alle Apple Watch-UI-Implementierungen.
- Plattformspezifische Design-Patterns (iOS: große Bildschirme, Touch; watchOS: kleine Bildschirme, Digital Crown, Haptics) müssen befolgt werden.

**Rationale**: Konforme SwiftUI-Muster, HIG-Compliance und watchOS 26 Liquid Glass APIs sichern Wartbarkeit, Plattformintegration, Barrierefreiheit und modernste Nutzererfahrung auf beiden Plattformen.

### IV. Plattformspezifische Entwicklung (iOS & watchOS)
- Funktionsparität zwischen iOS- und watchOS-App ist Pflicht, sofern Hardwarefunktionen nicht entgegenstehen.
- **KEINE geteilten Dateien**: Alle Implementierungen (UI, Business Logic, Models, Services) sind strikt plattformspezifisch und befinden sich in den jeweiligen Target-Ordnern.
- iOS-Dateien gehören ausschließlich in den `LiftVolt/` Target-Ordner.
- watchOS-Dateien gehören ausschließlich in den `LiftVolt (Watch) Watch App/` Target-Ordner.
- Code-Duplikation zwischen Plattformen ist akzeptiert und erwünscht für bessere Wartbarkeit und Build-Stabilität.
- UI-Komponenten werden **nicht** zwischen Plattformen geteilt (Apple's empfohlener Ansatz).
- watchOS-UI wird speziell für kleine Bildschirme und begrenzte Interaktionsmuster optimiert.
- iOS-UI nutzt größere Bildschirmflächen und Touch-Interaktionen vollständig aus.
- Watch-App ist primärer Begleiter für Live-Workouts; iOS-App dient Planung, Auswertung und Verwaltung.
- Daten-Synchronisation zwischen Geräten erfolgt über WatchConnectivity APIs und App Groups.

**Rationale**: Plattformspezifische Entwicklung ohne geteilte Module eliminiert Build-Komplexität, vereinfacht Dependency Management und folgt Apple's Designphilosophie. Code-Duplikation ist ein akzeptabler Trade-off für Build-Stabilität und plattformoptimierte Implementierungen.

### V. Operative Absicherungen ohne automatisierte Tests
- Automatisierte Tests sind nicht erforderlich; stattdessen MUSS jede Änderung eine strukturierte manuelle Testcheckliste durchlaufen.
- Checklisten dokumentieren HealthKit-Berechtigungen, Workout-Start, Live-Tracking, Abschlusszusammenfassung und Datenpersistenz.
- Build-Validierung erfolgt vorzugsweise über das MCP-Tool „XcodeBuild MCP" für alle Targets (iOS, watchOS). Alternativ ist die native „xcodebuild"-CLI zulässig, falls das MCP nicht verfügbar ist oder die Umgebung es erfordert. In beiden Fällen sind identische Targets zu bauen und ein non-interaktiver Modus zu verwenden.
- **Keine HTTP-Test-Dateien**: `.http`-Dateien sind untersagt, da LiftVolt eine lokale iOS/watchOS-App ohne Server-APIs ist. Test-Verifikation erfolgt ausschließlich über manuelle Markdown-Checklisten in `docs/manual-checks/`.
- Jede Änderung an Metriken oder Synchronisation MUSS in einer Markdown-Testnotiz manuell verifiziert werden.

**Rationale**: Ressourcen werden auf schnelle Iteration gelegt; definierte manuelle Prüfpfade sichern dennoch Trainingsqualität und Datenschutz.

## Produktleitplanken
- Zielgruppe: Fitnessbewusste Nutzer:innen, die präzise Trainingsdatenerfassung auf iPhone und Apple Watch wünschen.
- Plattformen: iOS 18+, watchOS 11+; Unterstützung für Apple Health-Datentypen (Herzfrequenz, Energie, Distanz, Trainingsroute).
- Datenspeicherung: Primär lokal (Core Data oder AppStorage). Cloud-Sync nur nach explizitem Nutzer-Opt-in und DSGVO-konformer Dokumentation.
- Barrierefreiheit: Alle Screens müssen Dynamic Type, VoiceOver-Beschriftungen und Kontrastanforderungen erfüllen.
- Performance: Live-Tracking MUSS 60 fps UI-Updates auf iPhone und 30 fps auf Apple Watch halten; Hintergrundverarbeitung MUSS energiesparend sein.

## Arbeitsweise
- Architektur: Klare Trennung zwischen Datenzugriff (HealthKit/WorkoutKit), Domänenlogik und Präsentationsschicht. Verwende Protokolle und Test-Doubles zur Entkopplung, wo sinnvoll für manuelle Prüfungen. **Alle Komponenten sind strikt plattformspezifisch** - keine geteilten Dateien zwischen iOS und watchOS Targets.
- Projektstruktur: Wir arbeiten im Repository (CLI/Editor), verändern die bestehende Ordnerstruktur jedoch nicht. Neue Dateien oder Unterordner werden ausschließlich innerhalb der vorhandenen Struktur ergänzt (keine Verschiebungen/Löschungen bestehender Ordner). Die Datei `LiftVolt.xcodeproj/project.pbxproj` wird nie manuell editiert; Anpassungen daran erfolgen, falls nötig, ausschließlich durch dich in Xcode.
- Core Data Codegen-Policy: Für neue Core-Data-Entitäten verwenden wir ausschließlich das Xcode-Codegen der `.xcdatamodeld`. Es werden keine `+CoreDataClass.swift`/`+CoreDataProperties.swift` Dateien manuell eingecheckt. Begleitende Logik kommt in separate Extensions (z. B. `LiftVolt/Shared/Models/WorkoutSegment.swift`) ohne Duplikation generierter Properties. Begründung: verhindert "Multiple commands produce …"-Fehler und Doppeldefinitionen.
- Entwicklungsprozess: Feature-Branches folgen dem `/specify → /plan → /tasks → /implement`-Workflow mit manuellen Testchecklisten als verpflichtendem Abschluss. Jede Task-Implementierung ist erst abgeschlossen, wenn sowohl der iOS- als auch der watchOS-Build über XcodeMCP erfolgreich validiert wurde.
- UI-Entwicklung: Separate UI-Komponenten für iOS und watchOS gemäß Apple's Empfehlungen und Human Interface Guidelines. watchOS-UI folgt watchOS HIG (kompakte Layouts, Digital Crown, Haptic Feedback); iOS-UI folgt iOS HIG (Touch-Optimierung, große Bildschirme, Gestenerkennung).
- Dokumentation: Jede neue Funktion dokumentiert Metrikdefinition, HealthKit-Berechtigungen, Nutzerfluss und die zugehörige manuelle Prüfsequenz in `docs/` oder projektspezifischen Ordnern.
- Sicherheit & Datenschutz: Führe regelmäßige Audits für Berechtigungen durch; Logging darf keine Gesundheitsdaten enthalten.
- Monitoring: Nutze Apple MetricKit oder Alternativen zur Nachverfolgung von Abstürzen und Performance.

## Governance
- Die Verfassung ist bindend für alle Artefakte (Specs, Pläne, Tasks, Implementierungen). Abweichungen sind schriftlich zu genehmigen.
- Amendments: Änderungen bedürfen Review durch Projektverantwortliche und müssen im Repo dokumentiert werden.
- Versionierung: Semantic Versioning (MAJOR.MINOR.PATCH). MAJOR bei Prinzipänderungen, MINOR bei neuen Leitplanken, PATCH bei Klarstellungen.
- Compliance Review: Vor jedem Release erfolgt ein Check auf Prinzip-Erfüllung (Datenzugriff, manuelle Prüfpfade, Plattformparität, SwiftUI-Standards).
- Tooling: Builds werden mit „XcodeBuild MCP" (bevorzugt) oder alternativ mit der nativen „xcodebuild"-CLI durchgeführt; Markdown-Checklisten in `docs/manual-checks/` dienen als verbindliche Nachweise für manuelle Tests.

**Version**: 1.3.2 | **Ratified**: 2025-09-28 | **Last Amended**: 2025-10-06