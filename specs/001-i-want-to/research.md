# Phase 0 Research: Fitness-Workout-Tracking

## Decision Matrix

### HealthKit & WorkoutKit Synchronisation
- **Decision**: Verwenden des Apple-empfohlenen Partner-App-Patterns mit deterministischer Priorität zugunsten der Apple Watch.
- **Rationale**: Die Watch erfasst primär Live-Daten; Apple-Dokumentation fordert konsistente Steuerung und Beenden auf dem Ursprungsgerät.
- **Alternativen**:
  - Symmetrische Steuerung ohne Priorität → verworfen wegen Konfliktgefahr und widerspricht Apple-Leitlinien.
  - Nur iPhone-gestützte Workouts → verworfen, da watchOS-Funktionalität Hauptnutzerbedürfnis ist.

### Persistenz der Workout-Daten
- **Decision**: Core Data Shared Persistent Store zwischen iOS und watchOS mit App Group.
- **Rationale**: Bietet strukturierte Speicherung, Historienfilterung und Synchronisation über App Group; SwiftUI-Integration via `@Query` möglich.
- **Alternativen**:
  - AppStorage/NSUserDefaults → unzureichend für komplexe Metriken und Kilometersplits.
  - Externe Cloud → gegen Verfassungsprinzip (lokale Verarbeitung).

### ActivityKit für Live-Anzeigen
- **Decision**: Keine Live Activity in Version 1, Fokus auf native Screens auf iPhone/Watch.
- **Rationale**: Scope begrenzen, manuelle Prüfung fokussiert; optional später ergänzbar.
- **Alternativen**:
  - Sofortige ActivityKit-Integration → erhöht Komplexität ohne klare Anforderung.
  - Hintergrund-Benachrichtigungen → für kontinuierliches Tracking nicht geeignet.

### Design Language & Layout
- **Decision**: Verwendung aktueller Apple Human Interface Guidelines (2025) inkl. Dynamic Type, SF Symbols, Materialien.
- **Rationale**: Nutzeranforderung „so nah wie möglich an nativen Apple Apps“, erfüllt SwiftUI-Prinzipien.
- **Alternativen**:
  - Eigene Designbibliothek → widerspricht Nutzer- und Verfassungsvorgaben.

### Berechtigungen & Datenschutz
- **Decision**: Schrittweise HealthKit- und Standortberechtigungen mit kontextbezogenen Erklärungen; Logging ohne sensible Daten.
- **Rationale**: Verfassungsprinzip I, Apple Privacy Guidelines.
- **Alternativen**:
  - Einmalige Anfrage für alle Typen → kann abgelehnt werden, geringere Transparenz.

## Offene Punkte
Keine blockernden Unklarheiten. ActivityKit bleibt bewusst als zukünftige Erweiterung markiert.

## Research Checklist
- [x] HealthKit/WorkoutKit Best Practices geprüft
- [x] Persistenzstrategie gewählt
- [x] Apple Design Language Richtlinien bestätigt
- [x] Datenschutz-/Berechtigungsstrategie abgestimmt
