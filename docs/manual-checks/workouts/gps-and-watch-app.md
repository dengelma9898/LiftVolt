# GPS-Tracking & Watch-App Tests

## Kontext
- Device: iPhone 17 Pro (iOS 26.0 Simulator)
- Build: Debug `LiftVolt` (001-i-want-to branch)
- Companion-App: nicht installiert

## Testschritte
1. Outdoor-Workout „Laufen“ auf iOS gestartet.
2. In `ActiveWorkoutView` GPS-Status beobachtet.
3. 150 m Teststrecke gegangen, App im Vordergrund.
4. WatchConnectivity ohne Watch-App reproduziert (gekoppelte Uhr simuliert, App entfernt).

## Beobachtungen
- GPS-Indikator zeigt „GPS Stark“ (grün), Distanz aktualisiert in 10 m-Schritten, Pace in `mm:ss min/km`.
- Beim Fallback auf Significant-Change (Flugmodus kurz aktiviert) erscheint gelber Hinweis „GPS im Fallback-Modus“.
- Watch-Status meldet korrekt „LiftVolt Watch-App nicht installiert“ ohne Echtzeit-Zusicherung.
- Herzfrequenz/ Kalorien bleiben `—` ohne Companion-App – erwartetes Verhalten.

## Ergebnis
✅ iOS-ActiveWorkoutView verhält sich konsistent: Distanz/Pace funktionieren autark, Herzfrequenz wird erst nach Installation der Watch-App erwartet. Hinweise decken die Szenarien verständlich ab.
