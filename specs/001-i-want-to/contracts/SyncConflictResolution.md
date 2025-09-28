# Sync Conflict Resolution

## Objectives
- Deterministische Auflösung konkurrierender Eingaben zwischen iPhone und Apple Watch.
- Konsistenter Zustand in HealthKit und lokaler Persistenz.

## Priority Rules
1. **Watch Priority**: Befehle der Apple Watch werden vorrangig übernommen.
2. **Origin Enforcement**: Workouts, die auf der Watch gestartet wurden, müssen dort beendet werden (iOS zeigt Hinweis).
3. **Fallback**: iOS darf Workouts beenden, wenn sie dort gestartet wurden; Watch bestätigt automatisch.

## Conflict Scenarios
| Szenario | Erklärung | Lösung |
|----------|-----------|--------|
| Gleichzeitige Pause & Fortsetzen | Nutzer tippt auf beiden Geräten | Watch-Befehl gilt, iPhone aktualisiert UI |
| Stop auf iPhone bei Watch-Start | Nicht erlaubt laut Apple Docs | iPhone zeigt modalen Hinweis, keine Statusänderung |
| Verbindungsverlust Watch | Watch trackt weiter | Events werden nach Wiederverbindung in Reihenfolge gesendet |
| Doppelter Stop-Request | Mehrfachklick auf Stop | Erster Request sperrt weitere, Bestätigungsdialog bleibt aktiv |

## Event Ordering
- Alle Kommandos werden mit Timestamp erfasst.
- Watch sendet `syncAck` nach jeder erfolgreichen Aktion.
- iPhone speichert `pendingActions`; nach Bestätigung werden sie entfernt.

## Error Recovery
- Bei Konfliktstatus `conflict` → iPhone initiiert „Reconcile“-Flow:
  - Vergleiche `lastControlDevice`
  - Wende Prioritätsregel an
  - Aktualisiere `SyncState`
- Wenn beide Geräte uneinig bleiben >5 Sekunden → Nutzerprompt auf beiden Geräten, mit Hinweis Watch-Aktion auszuführen.

## Logging (Privacy)
- Nur Metadaten (Timestamps, Gerätequelle) protokollieren.
- Keine Herzfrequenz- oder Distanzwerte in Logs.
