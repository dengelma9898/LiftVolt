# WorkoutCoordinator Contract

## Purpose
Koordiniert Start-, Pause-, Fortsetzen- und Stop-Kommandos zwischen iOS- und watchOS-App für eine WorkoutSession.

## Responsibilities
- Initialisiert Workouts basierend auf Nutzeraktion und Gerät.
- Verwaltet Priorität: Eingaben von der Apple Watch setzen sich bei Konflikten durch.
- Synchronisiert Statusänderungen (active, paused, resumed, completed) bidirektional.
- Delegiert HealthKit-Operationen an das betreffende Gerät (Start/Stop/Pause).
- Informiert UI-Schichten über Statusupdates (Combine/async streams).

## Operations
| Operation | Trigger | Ausführendes Gerät | Ergebnis |
|-----------|---------|--------------------|----------|
| `startSession(activityType)` | Nutzer startet Workout (Home) | Ursprungsgerät | Erstellt HKWorkout, legt SyncState an |
| `pauseSession()` | Nutzer wählt Pause | Gerät mit aktueller Kontrolle | Workout pausiert auf beiden Geräten |
| `resumeSession()` | Nutzer wählt Fortsetzen | Gerät mit aktueller Kontrolle | Workout läuft weiter, SyncState aktualisiert |
| `requestStop()` | Nutzer wählt Stop | Beliebiges Gerät | Startet Bestätigungsfluss, sperrt zweite Eingaben |
| `confirmStop()` | Nutzer bestätigt Stop | Gerät gemäß Regeln (Watch falls Ursprung Watch) | Workout beendet, Daten persistiert |
| `syncStatus()` | Periodischer Timer oder Verbindung wiederhergestellt | Beide | Abgleich aller offenen Aktionen, Konfliktlösung |

## Conflict Resolution
1. Eingaben zeitgleich → Watch gewinnt, iPhone übernimmt Status.
2. Verbindungsausfall → Watch trackt autonom weiter, sobald Verbindung steht werden Events nachgespielt.
3. iPhone versucht Stop bei Watch-Start → iOS zeigt Hinweis „Bitte auf Apple Watch beenden“. Keine Statusänderung bis Watch bestätigt.

## Data Contracts
- `WorkoutSession` (siehe data-model.md)
- `SyncEvent`
  - `type` (start, pause, resume, stopRequested, stopConfirmed)
  - `sourceDevice` (watch, phone)
  - `timestamp` (Date)
  - `payload` (Optionale Metriken)
- Events werden in chronologischer Reihenfolge übertragen; Replay sichert Konsistenz.

## Error Handling
- HealthKit-Fehler → Anzeigen kontextbezogener Alerts, Logging ohne Gesundheitsdaten.
- Rechte entzogen → Session wird abgebrochen, Nutzerinfo mit Hinweis auf Einstellungen.
- Persistenzfehler → Wiederholungsversuch, ansonsten manuelle Sicherung im Quickstart dokumentieren.
