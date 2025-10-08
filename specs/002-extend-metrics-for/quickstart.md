# Quickstart & Manuelle Checkliste – Kilometer-Voice-Summary

## Vorbereitung
- HealthKit/WorkoutKit-Berechtigungen erteilen (iOS und Watch).
- In den App-Einstellungen prüfen: Watch-Benachrichtigungen AN, iPhone-Benachrichtigungen AN, Sprachansage AN.
- Gerätelautstärke anpassen oder Lautlos testen (Haptik-Fallback erwartet).

## Ablauf (Watch priorisiert)
1. Auf der Watch ein Outdoor-Workout starten.
2. Sich fortbewegen, bis die Distanz > 1.00 km anzeigt (GPS).
3. Erwartung: Haptik + lokale Benachrichtigung auf der Watch; Sprachansage der Metriken.
4. Falls Sprachansage aus/lautlos: Nur Haptik + Benachrichtigung, keine Sprache.
5. iPhone bleibt stumm, wenn eine Watch verbunden ist. Nur ohne Watch erfolgt die iPhone-Benachrichtigung.

## Validierung
- Inhalt der Benachrichtigung/Ansage enthält: Kilometerindex, Pace, Herzfrequenz, Zeit.
- Keine Doppelmeldungen bei kurzer Zeitfolge.
- Nach Workout-Ende in der iOS-Detailansicht: Segmentliste pro Kilometer vorhanden mit Durchschnittswerten.

## Sonderfälle
- Kein Internet: Funktioniert vollständig lokal.
- Intervalltraining/GPS-Schwankungen: Max. eine Meldung pro Kilometer; Mindestabstand 3 s.

## Troubleshooting
- Keine Stimme hörbar: Prüfe Voice-Setting, Lautstärke, Systemsprache.
- Doppelmeldungen: Einstellungen prüfen.
