# Feature Specification: Fitness-Workout-Tracking

**Feature Branch**: `001-i-want-to`  
**Created**: 2025-09-28  
**Status**: Draft  
**Input**: User description: "I want to build a fitness app. The fitness app should have a home screen where I can click a button that navigates me to a new view where I can choose one activity to start (we currently only want running, biking and hiking). When I start one of those activites we also start a healthkit workout with one of those activites selected. We see this active activity on a new screen with multiple values (time, distance, pace, heartrate) and can pause or stop the activity. When we want to stop an activity we must confirm that we really want to stop it (please also refer to the apple docs of how to handle synchronity between watch and ios app). When we confirm the stop, we see a summary view with all values overall and per kilometer. And we of course stop the healthkit workout. We want to use native swiftui components and processes, as less custom things as needed. We of course want to have layouts that are suitable for most of the screen sizes available. Layoutings should be swiftui ios watchos native."

## Clarifications

### Session 2025-09-28
- Q: Wie sollen Konflikte aufgelöst werden, wenn iPhone und Apple Watch gleichzeitig einen Start-, Pause- oder Stoppbefehl senden? → A: Apple Watch hat Priorität.
- Q: Wie soll sich das System verhalten, wenn die Apple Watch während eines laufenden Workouts die Verbindung zum iPhone verliert? → A: Watch trackt autonom weiter und synchronisiert.
- Q: Wie muss das Zusammenspiel beim Starten und Stoppen zwischen iOS- und watchOS-App aussehen? → A: Start auf Watch erfordert Beenden auf Watch; Start auf iOS darf auch auf Watch gestoppt werden.

## User Scenarios & Manual Validation *(mandatory)*

### Primary User Story
Eine fitnessaffine Person öffnet die LiftVolt-App, startet von der Home-Ansicht eine gewünschte Aktivität (Laufen, Radfahren oder Wandern), verfolgt das laufende Training mit den wichtigsten Metriken in Echtzeit und beendet den Workout nach einer Bestätigung mit einer aussagekräftigen Zusammenfassung der Gesamtdaten und Kilometersegmente.

### Manuelle Prüfszenarien
1. **Given** die App ist auf iPhone und Apple Watch installiert und notwendige HealthKit-Berechtigungen sind erteilt, **When** der Nutzer auf der Home-Ansicht den Trainingsstart auslöst und eine Aktivität auswählt, **Then** öffnet die Aktivitätsauswahl und der Workout startet mit der korrekten Aktivitätsart parallel auf iOS und watchOS.
2. **Given** ein Workout läuft und Zeit, Distanz, Pace sowie Live-Herzfrequenz werden angezeigt, **When** der Nutzer `Pause` wählt, **Then** werden die Messwerte eingefroren, der Workout bleibt im pausierten Zustand sichtbar und ein erneutes `Fortsetzen` setzt das Tracking synchron auf beiden Geräten fort; die Durchschnittsherzfrequenz bleibt bis zum Abschluss leer.
3. **Given** ein Workout läuft aktiv, **When** der Nutzer `Stop` auswählt, **Then** erscheint eine Bestätigungsabfrage, und erst nach expliziter Bestätigung endet der Workout, stoppt HealthKit auf beiden Geräten und zeigt die Zusammenfassung mit Gesamtwerten und Kilometeraufteilung.
4. **Given** ein Workout wurde auf der Apple Watch gestartet, **When** der Nutzer versucht, auf dem iPhone zu stoppen, **Then** weist die iOS-App darauf hin, das Workout direkt auf der Watch zu beenden.
5. **Given** ein Workout wurde auf dem iPhone gestartet und die Watch-App ist geöffnet, **When** der Nutzer das Workout auf der Watch beendet, **Then** wird die Beendigung akzeptiert und der Status synchronisiert sich zurück auf das iPhone.

### Edge Cases & Sonderprüfungen
- Wie reagiert das System, wenn der Nutzer eine Aktivität startet, während bereits ein laufender Workout existiert (Parallelstart verhindern oder Fortsetzung anbieten)?
- Wie verhält sich die Synchronisation, wenn iPhone oder Watch vorübergehend keine Verbindung haben (Apple-Leitfaden zur Workout-Synchronität beachten)?
- Welche zusätzlichen manuellen Kontrollen sind nötig, um fehlerhafte HealthKit-Berechtigungen oder abgelehnte Zugriffe zu erkennen?
- Wie wird die nachträgliche Synchronisation mit dem iPhone verifiziert, nachdem die Watch autonom weitergetrackt hat?
- Welche Nutzerhinweise erscheinen, wenn Start-/Stop-Regeln (z. B. Beenden auf falschem Gerät) verletzt werden?

## Requirements *(mandatory)*

### Functional Requirements
- **FR-001**: System MUSS auf der Home-Ansicht einen klar gekennzeichneten Einstiegspunkt zum Starten eines Workouts für Laufen, Radfahren und Wandern bereitstellen.
- **FR-002**: System MUSS bei Auswahl einer Aktivität die passende Workout-Kategorie in HealthKit starten und sicherstellen, dass iOS- und watchOS-App synchronisiert bleiben (laut aktuellen Apple-Leitlinien).
- **FR-003**: Nutzer:innen MÜSSEN während des aktiven Workouts die Metriken Zeit, Distanz, Pace und Live-Herzfrequenz in Echtzeit sehen können.
- **FR-004**: System MUSS eine Pausefunktion anbieten, die die Anzeige der letzten Messwerte einfriert und den Workout in HealthKit pausiert.
- **FR-005**: System MUSS beim Versuch, einen Workout zu beenden, eine Bestätigung einholen und erst danach den Workout endgültig stoppen und HealthKit beenden.
- **FR-006**: System MUSS nach Abschluss eine Zusammenfassung mit Gesamtwerten sowie pro Kilometer Segmentdaten anzeigen.
- **FR-007**: Oberfläche MUSS ausschließlich native SwiftUI-Layouts verwenden und für gängige iPhone- und Apple-Watch-Displaygrößen adaptive Layouts bereitstellen (gemäß Projektverfassung Abschnitt „SwiftUI-Best Practices ohne Custom Layouts“).
- **FR-008**: System MUSS sicherstellen, dass der Start, die Pausensteuerung und das Stoppen auf iPhone und Apple Watch konsistent ausgelöst werden können; bei parallelen Eingaben hat die Apple Watch Priorität, und das iPhone muss den synchronisierten Zustand übernehmen.
- **FR-009**: System MUSS die Nutzer:innen über fehlende oder widerrufene HealthKit-Berechtigungen informieren und einen Reparaturpfad anbieten.
- **FR-010**: System MUSS sicherstellen, dass die Apple Watch bei Verbindungsabbruch autonom weiter trackt, anschließend die fehlenden Daten mit dem iPhone synchronisiert und mögliche Konflikte gemäß Priorität auflöst.
- **FR-011**: Wenn ein Workout auf der Apple Watch gestartet wurde, MUSS es auf der Watch beendet werden; die iOS-App darf das Beenden nur anstoßen, indem sie den Nutzer zum Abschluss auf der Watch auffordert.
- **FR-012**: Wenn ein Workout auf dem iPhone gestartet wurde, MUSS die Apple Watch automatisch eine korrespondierende Session starten und darf den Workout direkt stoppen; die iOS-App MUSS den Statuswechsel übernehmen.

### Key Entities
- **Workout-Aktivität**: Repräsentiert einen laufenden oder abgeschlossenen Workout inkl. Aktivitätstyp (Laufen, Radfahren, Wandern), Start-/Endzeit, Status (aktiv, pausiert, gestoppt) und referenzierten HealthKit-Workout.
- **Workout-Metriken**: Aggregierte Zeit-, Distanz-, Pace- und Herzfrequenzwerte (Durchschnitt erst nach Abschluss), sowohl als Gesamtsummen als auch aufgeteilt nach Kilometern.
- **Synchronisationsstatus**: Abbild des Live-Zustands zwischen iOS- und watchOS-App (verknüpft mit Apple-Leitlinien zur deterministischen Konfliktauflösung).

## Review & Acceptance Checklist
- [x] No implementation details (languages, frameworks, APIs)
- [x] Focused on user value und Geschäftsziele
- [x] Written for non-technical stakeholders
- [x] Alle Pflichtsektionen befüllt

- [x] Keine [NEEDS CLARIFICATION]-Marker verbleiben
- [x] Anforderungen sind manuell prüfbar und eindeutig
- [x] Erfolgskriterien sind messbar und dokumentiert
- [x] Scope ist klar abgegrenzt
- [x] Abhängigkeiten und Annahmen benannt

## Execution Status
- [x] User description parsed
- [x] Key concepts extracted
- [x] Ambiguities marked
- [x] User scenarios defined
- [x] Requirements generated
- [x] Entities identified
- [ ] Review checklist passed
