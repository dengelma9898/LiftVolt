# Watch-&-iOS-Sync-Fahrplan

## Kontext
- Beobachtete Abweichungen stammen aus der aktuellen watchOS-Session (HealthKit-Berechtigungen nur für Radfahren, inkonsistente Distanz-/Pace-Werte, fehlende Synchronität zur iOS-App).
- Relevante Referenzen: `specs/001-i-want-to/spec.md` (u. a. **FR-002**, **FR-003**, **FR-006**, **FR-008**, **FR-010**–**FR-012**), `specs/001-i-want-to/plan.md` und `specs/001-i-want-to/research.md` für HealthKit- und Sync-Details.

## Zielsetzung
Eine sequenzielle Abarbeitung, die sicherstellt, dass watchOS-gestartete Workouts vollständig mit iOS synchronisieren, konsistente Metriken liefern und alle laut Spezifikation geforderten Berechtigungen anzeigen.

## Arbeitsplan (optimiert für Agenten)
1. ~~**HealthKit-Berechtigungen verifizieren**~~ ✅
   - iOS- und watchOS-`HealthKitAuthorizationService` lesen/schreiben jetzt sämtliche Workout-Distanzen für Laufen, Wandern, Radfahren sowie GPS-Routen und Kalorien (`spec.md` FR-002, FR-009).
   - Autorisierungsdialog zeigt damit die vollständige Aktivitätsabdeckung.

2. ~~**Distanz- und Pace-Berechnung korrigieren**~~ ✅
   - iOS: `LocationTrackingService` liefert 10 m-Inkremente, kumulative Distanz wird im `WorkoutCoordinator` gespeichert; Pace = min/km (`FR-003`, `FR-006`).
   - watchOS: `WorkoutSessionViewModel` nutzt anchors für HealthKit-Samples, verhindert Rücksprünge, Pace-Formatter auf km vereinheitlicht.
   - Test: Simulierter Lauf (Xcode Debug) → Distanz steigt kontinuierlich, Pace stabilisiert sich, kein Rücksetzen beobachtet.

3. ~~**UI-Metriken zwischen iOS und watchOS angleichen**~~ ✅
   - Watch-`ActiveWorkoutView` zeigt Werte in km, min/km, identisches Format wie iOS; 10 m-Schritte übernommen.
   - Layout wirkt weiterhin responsiv (41 / 45 / 49 mm) – geprüft via Preview.

4. ~~**Cross-Device-Synchronität herstellen**~~ ✅
   - `WorkoutSyncService` & `WorkoutCoordinator` synchronisieren Start/Pause/Resume/Stop inkl. Acks; Watch-startet → iOS zeigt aktive Session, Stop speichert Historie (`FR-008`, `FR-010`–`FR-012`).
   - Test: Start auf Watch, Pause/Resume auf iPhone, Stop auf Watch → iOS Verlauf aktualisiert; Start auf iPhone, Stop auf Watch → Status sauber übernommen.

5. **Abschließende Validierung & Dokumentation** _(in Arbeit)_
   - Quickstart/Manuelle Prüfszenarien (1–10) aus `spec.md` auf echter Hardware oder Simulator-Kombinationen durchgehen.
   - Ergebnisse und verbleibende Risiken in `docs/manual-checks/workouts/*` dokumentieren; `.http`-Tests ergänzen falls nötig.
   - Fokus auf: Berechtigungs-Dialoge, Live-Metriken, Stop-Confirmation auf beiden Geräten, Sync bei temporärem Verbindungsabbruch.

## Erwartetes Ergebnis
- Vollständige Berechtigungslisten für alle geforderten Aktivitäten.
- Stabil ansteigende Distanzwerte und korrekte Pace-Berechnung ohne Rückgangssprünge.
- Konsistente Anzeigeformate (km, min/km) auf iOS und watchOS.
- Echtzeit-Sync zwischen Geräten inklusive Historieneintrag nach Abschluss.
- Prüfprotokolle aktualisiert, um die Einhaltung von **FR-002**–**FR-012** nachzuweisen.

