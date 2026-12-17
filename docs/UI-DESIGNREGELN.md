# UI-Designregeln (Stil 7a „Technik Petrol“)

Gilt für jede Oberfläche im Spiel: HUD, Panels, Menüs, Karten, Meldungen,
Konsole und farbige Markierungen in der 3D-Ansicht. Von Silu am 2026-12-17
gewählt. Entwurf: Design-Canvas „Fabrik-UI“, Board „7a · Technik Petrol“.

Alle Farben, Ecken und Schriften stehen in `src/ui/ui_theme.gd`. Kein anderes
Skript setzt eine UI-Farbe als Zahl oder Hex-Code. Wer eine neue Farbe braucht,
legt sie dort an.

## Farben

| Name | Wert | Wofür |
|---|---|---|
| `PANEL` | #16191c, 94 % deckend | Panels, Karten, Leisten |
| `PANEL_2` | Weiss 6 % | Knöpfe, erhöhte Flächen im Panel |
| `SUNKEN` | Schwarz 35 % | Eingabefelder, Balken-Hintergrund |
| `LINE` | Weiss 13 % | Rahmen, Trennlinien |
| `TEXT` | #e9edf1 | normaler Text |
| `TEXT_DIM` | #9ea9b4 | Beschriftungen, Nebeninfos |
| `ACCENT` | #127c83 (Petrol) | aktiver Knopf, Auswahl, Hauptaktion |
| `ACCENT_HOVER` | #1a9aa2 | Hover auf aktiv, Linie oben und Eck-Markierungen am Panel (`CORNER`) |
| `ACCENT_EDGE` | #0b5357 | Unterkante aktiver Knöpfe |
| `TEAL` | #3fb6bd | Petrol hell: Linien, Tasten-Namen, Auslastung |
| `OK` | #7fd88f | läuft, genug Geld, Kasse |
| `WAIT` | #f2b84b | wartet, Hinweis, Meldung |
| `BAD` | #ef6b6b | blockiert, Fehler, zu wenig Geld |
| `GREY` | #6b737c | aus, Edit-Modus |

- Es gibt genau eine Akzentfarbe: Petrol. Ampelfarben (OK, WAIT, BAD) nur für
  Zustände, nie als Schmuck.
- Weisse Schrift auf Petrol hat mindestens 4,5:1 Kontrast.
- In BBCode-Texten stehen Platzhalter `{DIM}`, `{OK}`, `{WAIT}`, `{BAD}`,
  `{ACCENT}`; `UiTheme.bb()` setzt die Palette ein.
- Die 3D-Ansicht (Status-Marker, Auswahl, Dock-Kopplung, Bau-Vorschau) nimmt
  dieselben Farben aus `UiTheme`.

## Formen

- Panels: Ecken 6 px, 1 px Rahmen in `LINE`, oben eine 2 px Petrol-Linie über die ganze Breite,
  Eck-Markierungen in Petrol an allen vier Ecken, oben bündig an der Linie (`UiTheme.decorate`, macht
  `_panel()` im HUD automatisch).
- Knöpfe: Ecken 4 px, flach, dunkle Unterkante 2 px. Aktiv = Petrol-Fläche mit
  dunkler Petrol-Kante.
- Balken: Ecken 2 px, in Segmente geteilt (`UiTheme.segment`).
- Statuslampe: kleiner Punkt mit Schein (`UiTheme.lamp`).

## Schrift

- Normaltext: Standardschrift, 15 px; Beschriftungen 12–13 px in `TEXT_DIM`.
- Zahlen, Preise, Messwerte, Teilenummern und Konsole: Monoschrift
  (`UiTheme.mono()`).
- Abschnittstitel in Listen: GROSSBUCHSTABEN, 12 px, `TEXT_DIM`.

## Technische Details

- Baumenü: jede Zeile hat oben rechts eine Teilenummer (M-01, M-02 …) und eine
  Statuslampe: grün = bezahlbar, rot = zu wenig Geld.
- Meldung (Toast): dunkles Panel, linker Rand 4 px in `WAIT`.
