# Contract: Voice Summary (TTS) je Kilometer

Engine: AVFoundation `AVSpeechSynthesizer`

Locale:
- Default: Systemlocale
- Override: `NotificationPreferences.localeIdentifier`

Rate/Voice:
- Rate: 0.5 (empfohlen), anpassbar 0.4–0.6
- Voice: Standardstimme der Locale

Template (lokalisiert):
- de: "Kilometer {n}. Pace {pace_mm_ss} pro Kilometer. Herzfrequenz {bpm} Schläge pro Minute. Zeit {time_mm_ss}."
- en: "Kilometer {n}. Pace {pace_mm_ss} per kilometer. Heart rate {bpm} beats per minute. Time {time_mm_ss}."

Haptik-Fallback:
- Wenn `voiceSummaryEnabled == false` oder Gerät lautlos, Watch spielt Haptik ab; iPhone zeigt nur Benachrichtigung.

Concurrency:
- Unterbreche laufende Utterances bei neuem Kilometer; max. eine parallele Ansage.
