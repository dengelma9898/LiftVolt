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

### Session 2025-09-30 - Implementation Fixes
- **Issue**: Workout-Metriken (Zeit, Herzfrequenz, Distanz, Tempo) wurden nicht korrekt aktualisiert → **Fix**: ViewModel-Synchronisation zwischen ActivitySelectionView und ActiveWorkoutView behoben; echte HealthKit-Queries implementiert statt Simulation.
- **Issue**: Timer zeigte statische "0:00" anstelle der verstrichenen Zeit → **Fix**: Echte Zeitberechnung basierend auf Workout-Startzeit implementiert mit 1-Sekunden-Updates.
- **Issue**: Herzfrequenz, Distanz und aktive Energie zeigten keine Live-Daten → **Fix**: HKAnchoredObjectQuery für Echtzeit-HealthKit-Daten mit MainActor-Synchronisation implementiert.
- **Issue**: Responsive Design fehlte für verschiedene Apple Watch Größen → **Fix**: WatchDeviceMetrics für 41mm-46mm+ Uhren mit adaptiven Schriftgrößen und Abständen implementiert.
- **Issue**: Navigation-Controller-Fehler beim Workout-Stopp → **Fix**: Sheet-basierte Navigation anstelle von NavigationDestination für StopConfirmationView implementiert.
- **Issue**: Distanzmessung blieb auf 0m → **Fix**: iOS-spezifischer LocationTrackingService mit 10m-Inkrementen, Tempo in min/km und GPS-Fallback auf Significant-Change eingeführt.
- **Issue**: UI zeigte falsche Watch-Verbindungsstatus → **Fix**: ActiveWorkoutView informiert differenziert über gekoppelte Watch, installierte Companion-App und GPS-Fallback.
- **Technical**: watchOS 26 Liquid Glass APIs (.glassEffect(), GlassEffectContainer, .buttonStyle(.glass)) und moderne Toolbar APIs implementiert.
- **Architecture**: Platform-spezifische Implementierung ohne geteilte Dateien; iOS und watchOS Targets vollständig getrennt für Build-Stabilität.

## User Scenarios & Manual Validation *(mandatory)*

### Primary User Story
Eine fitnessaffine Person öffnet die LiftVolt-App, startet von der Home-Ansicht eine gewünschte Aktivität (Laufen, Radfahren oder Wandern), verfolgt das laufende Training mit den wichtigsten Metriken in Echtzeit und beendet den Workout nach einer Bestätigung mit einer aussagekräftigen Zusammenfassung der Gesamtdaten und Kilometersegmente.

### Manuelle Prüfszenarien
1. **Given** die App ist auf iPhone und Apple Watch installiert und notwendige HealthKit-Berechtigungen sind erteilt, **When** der Nutzer auf der Home-Ansicht den Trainingsstart auslöst und eine Aktivität auswählt, **Then** öffnet die Aktivitätsauswahl und der Workout startet mit der korrekten Aktivitätsart parallel auf iOS und watchOS.
2. **Given** ein Workout läuft und Zeit, Distanz, Pace sowie Live-Herzfrequenz werden angezeigt, **When** der Nutzer `Pause` wählt, **Then** werden die Messwerte eingefroren, der Workout bleibt im pausierten Zustand sichtbar und ein erneutes `Fortsetzen` setzt das Tracking synchron auf beiden Geräten fort; die Durchschnittsherzfrequenz bleibt bis zum Abschluss leer.
3. **Given** ein Workout läuft aktiv, **When** der Nutzer `Stop` auswählt, **Then** erscheint eine Bestätigungsabfrage, und erst nach expliziter Bestätigung endet der Workout, stoppt HealthKit auf beiden Geräten und zeigt die Zusammenfassung mit Gesamtwerten und Kilometeraufteilung.
4. **Given** ein Workout wurde auf der Apple Watch gestartet, **When** der Nutzer versucht, auf dem iPhone zu stoppen, **Then** weist die iOS-App darauf hin, das Workout direkt auf der Watch zu beenden.
5. **Given** ein Workout wurde auf dem iPhone gestartet und die Watch-App ist geöffnet, **When** der Nutzer das Workout auf der Watch beendet, **Then** wird die Beendigung akzeptiert und der Status synchronisiert sich zurück auf das iPhone.

### Implementierungs-Validierung (Post-Fix)
6. **Given** ein Workout ist auf der Apple Watch gestartet, **When** der Nutzer die ActiveWorkoutView öffnet, **Then** MUSS der Timer die korrekte verstrichene Zeit seit Workout-Start anzeigen und jede Sekunde aktualisieren (nicht statisch "0:00").
7. **Given** ein aktiver Workout läuft mit HealthKit-Berechtigung, **When** der Nutzer die Metriken-Seite betrachtet, **Then** MÜSSEN Herzfrequenz, Distanz und aktive Energie Live-Daten von HealthKit anzeigen und alle 1-2 Sekunden aktualisieren.
8. **Given** die App läuft auf verschiedenen Apple Watch Größen (41mm, 45mm, 46mm+), **When** der Nutzer die UI betrachtet, **Then** MÜSSEN Schriftgrößen, Abstände und Button-Größen responsiv an die Bildschirmgröße angepasst sein.
9. **Given** ein Workout läuft und der Nutzer wählt "Stop", **When** die StopConfirmationView erscheint, **Then** MUSS eine native Zurück-Schaltfläche vorhanden sein und "Workout beenden" MUSS funktional das Workout stoppen ohne Navigation-Fehler.
10. **Given** ein Workout ist aktiv, **When** der Nutzer zwischen Metriken- und Kontroll-Seite wechselt, **Then** DARF kein Flackern auftreten und die Digital Crown MUSS für Navigation funktionieren.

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
- **Workout-Metriken**: Aggregierte Zeit-, Distanz-, Pace- und Herzfrequenzwerte (Durchschnitt erst nach Abschluss), sowohl als Gesamtsummen als auch aufgeteilt nach Kilometern. Implementiert mit HKAnchoredObjectQuery für Echtzeit-Updates alle 1-2 Sekunden.
- **Synchronisationsstatus**: Abbild des Live-Zustands zwischen iOS- und watchOS-App (verknüpft mit Apple-Leitlinien zur deterministischen Konfliktauflösung).
- **Responsive UI-Metriken**: WatchDeviceMetrics-System für adaptive Layouts basierend auf Apple Watch Größe (41mm=small, 45mm=standard, 46mm+=large) mit skalierten Schriftgrößen, Abständen und Button-Dimensionen.
- **ViewModel-Synchronisation**: Geteiltes WorkoutSessionViewModel zwischen ActivitySelectionView und ActiveWorkoutView zur Sicherstellung konsistenter Datenaktualisierung ohne doppelte Instanzen.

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
- [x] Core implementation completed (2025-09-30)
- [x] HealthKit integration with real-time metrics
- [x] Responsive watchOS UI for all Apple Watch sizes
- [x] Navigation and UX fixes implemented
- [x] Distanz- und Pace-Tracking inkl. GPS-Statusindikator integriert
- [x] Both iOS and watchOS targets build successfully
- [ ] Review checklist passed
- [ ] Full cross-platform synchronization (pending)
- [ ] Workout summary view (pending)
