# Quickstart: Fitness-Workout-Tracking

## Vorbereitung
- Installiere aktuelle Builds auf iPhone (iOS 18) und Apple Watch (watchOS 11).
- Stelle sicher, dass beide Geräte gekoppelt sind und Health-App zurückgesetzt wurde (Testprofil).
- Öffne die App auf beiden Geräten; prüfe, dass keine offenen Workouts existieren.

## Checkliste 1: HealthKit & Berechtigungen
1. iOS-App öffnen → Onboarding-Screen erklärt Datennutzung → „Weiter“ wählen.
2. HealthKit-Dialog bestätigen (Workout, Herzfrequenz, Distanz, Energie).
3. watchOS-App öffnen → gleiches Vorgehen, Berechtigungen akzeptieren.
4. Navigiere zu Einstellungen → verifiziere, dass alle benötigten Typen auf „Erlaubt“ stehen.
5. Schließe Checkliste mit Screenshot der Berechtigungsübersicht.

## Checkliste 2: Workout-Start auf iPhone
1. iPhone-Home-Screen → „Workout starten“ tippen.
2. Aktivität „Laufen“ wählen → Workout sollte auf iPhone und Watch starten.
3. Watch zeigt Live-Metriken (Zeit, Distanz, Pace, Herzfrequenz).
4. iPhone zeigt identische Metriken; SyncStatus = „synced“.
5. Stop auf Apple Watch auslösen → Bestätigen → iPhone zeigt Zusammenfassung mit Kilometersegmenten.

## Checkliste 3: Workout-Start auf Apple Watch
1. Watch-App öffnen → „Workout starten“ → Aktivität „Radfahren“.
2. iPhone zeigt Hinweis „Workout auf Watch gestartet“.
3. Versuche, auf iPhone zu stoppen → Hinweis „Bitte auf der Watch beenden“.
4. Stop auf Watch bestätigen → iPhone übernimmt Abschlussdaten.

## Checkliste 4: Pause & Fortsetzen
1. Workout auf iPhone starten (Aktivität „Wandern“).
2. Auf Watch „Pause“ tippen → beide Geräte zeigen pausierten Zustand.
3. Auf iPhone „Fortsetzen“ → Zustand wechselt auf beiden Geräten zu „aktiv“.
4. Prüfe, dass Gesamtzeit die Pause korrekt berücksichtigt.

## Checkliste 5: Verbindungsverlust
1. Workout auf Watch starten.
2. iPhone in Flugmodus versetzen → Watch trackt weiter (Status: `watchStatus=disconnected`).
3. Nach 2 Minuten Flugmodus deaktivieren → SyncState wechselt zu „synced“.
4. Überprüfe, dass Distanz/Zeit während der Trennung korrekt nachgetragen wurden.

## Checkliste 6: Zusammenfassung & Datenpersistenz
1. Workout (irgendeine Aktivität) abschließen.
2. Zusammenfassung prüfen: Gesamtwerte + Kilometerliste.
3. App neu starten → Historie zeigt abgeschlossene Session mit identischen Werten.
4. Core Data Debug-Tool (z. B. `simctl io`) nutzen, um Persistenz zu verifizieren (falls möglich).

## Datenschutz-Validierung
- Bestätige, dass keine Herzfrequenz-/Distanzwerte in Logs landen (Konsole prüfen).
- Prüfe, dass Export/Sharing-Funktionen (falls vorhanden) deaktiviert oder anonymisiert sind.

## Abschluss
- Alle Checklisten abhaken.
- Ergebnisse in `docs/manual-checks/workouts/` dokumentieren (Screenshots, Notizen).
