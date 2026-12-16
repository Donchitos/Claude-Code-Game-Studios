# Fabrik-Modus (Phase 0) – Stand Schritt 3

## Starten
1. Godot 4.7.2 installieren (godotengine.org, Standard-Version, nicht .NET).
2. In Godot "Importieren" → `project.godot` in diesem Ordner wählen → F5.

Für einen schnellen Einstieg: Konsole öffnen (F1 oder ^) und eines der
Beispiele bauen, dann Tab drücken (Live-Modus):
- `/demo stahl`: Erz → Eisen → Stahl → Bleche
- `/demo pc`: PC-Endmontage, gefüttert von fünf Zuliefer-Docks
- `/demo oel`: Rohöl-Paletten → Flüssig-Entpacker → Rohr → zwei Raffinerien;
  Kunststoff-Granulat geht über einen Palettierer, Benzin über Rohr und
  Flüssig-Palettierer als Paletten hinaus
- `/demo musterhalle`: je Sektor eine Maschine in Stufe I, II und III
  (braucht ein grosses Grundstück: `/addplot gross`)

## Steuerung
| Aktion | Eingabe |
|---|---|
| Bauen / Auswählen | Linksklick |
| Band legen | Förderband wählen (B), mit gedrückter Maustaste ziehen |
| Rohr legen | Rohrleitung wählen (P), mit gedrückter Maustaste ziehen |
| Drehen | R |
| Abreissen | Rechtsklick (oder X und Klicken/Ziehen) |
| Kamera schwenken | Rechte Maustaste ziehen, WASD |
| Kamera drehen/neigen | Mittlere Maustaste oder Shift + rechte Maustaste, Q/E |
| Zoom | Mausrad |
| Live/Edit umschalten | Tab (Edit-Modus hält die Zeit an) |
| Pause / Tempo | Leertaste, 1 / 2 / 3 |
| Debug-Konsole | F1 oder ^ |

## Regeln, die man wissen muss
- Ein Band, das in eine Maschine zeigt, liefert hinein. Ein Band direkt neben
  einer Maschine, das von ihr weg zeigt, nimmt den Ausstoss mit.
- Docks gehen nur an den Rand des Grundstücks.
- Ein gerades Band trägt 60 Stück pro Minute, ein Band in einer Kurve nur 36.
- Die Ampel bewertet die letzte Minute: grün ab 90 % Auslastung, gelb wartet
  meist auf Nachschub, rot ist meist blockiert.
- Maschinen lassen sich im Edit-Modus im Infofeld rechts auf Stufe II
  (×1.5) und III (×2.2) ausbauen. Abriss gibt alles zurück, auch den Ausbau.
- Eingangs-Docks liefern jedes Produkt (Liste im Infofeld), nicht nur
  Rohstoffe, wahlweise als Einzelstücke oder als Paletten. Flüssigkeiten
  kommen immer als Tank-Paletten.

### Rohrleitungen und Flüssigkeiten
- Flüssigkeiten werden in Litern gerechnet. Maschinen mit Flüssigkeiten
  (Raffinerien, Chemiewerke, Käserei …) nehmen und geben sie über
  Rohrleitungen, die an die Maschine grenzen.
- Rohre, die sich berühren, sind ein Netz. Ein Netz führt nur eine
  Flüssigkeit: die erste, die hineinläuft. Ein Rohr, das zwei Netze mit
  verschiedenen Flüssigkeiten verbinden würde, lässt sich nicht bauen.
  "Rohrnetz leeren" im Infofeld (oder `/flush`) macht ein Netz wieder frei.
- Ein Netz trägt höchstens 1200 L pro Minute. Ab 16 Rohrstücken sinkt der
  Durchfluss um 2 % pro Stück (bis auf 40 %). Mehr Durchsatz heisst also:
  kurze Netze, oder mehrere Netze nebeneinander mit einer Zelle Abstand.
- Rohre dürfen über Förderbänder laufen, aber nicht durch Maschinen.
  Abreissen auf so einer Zelle nimmt zuerst das Rohr weg.

### Paletten
- Paletten sind gratis und unendlich, sie fassen nur Ware zusammen
  (fest: 50 Rohstoffe, 40 Zwischenprodukte oder 8 Endprodukte; flüssig: 1000 L).
- Palettierer: Band hinein, Paletten auf ein wegführendes Band.
  Entpacker: Paletten hinein, Einzelstücke hinaus.
- Flüssig-Palettierer: füllt aus dem angrenzenden Rohr eine Tank-Palette.
  Flüssig-Entpacker: leert Tank-Paletten ins angrenzende Rohr.
- Ausgangs-Docks verladen 90 Stück und zusätzlich 6 Paletten pro Minute.
  Wer viel verschickt, palettiert also vorher.
- Maschinen nehmen keine Paletten an: vorher entpacken.
- Baumenü: Kategorie wählen oder suchen, z. B. "Kupfer" findet alle
  Maschinen, die Kupfer brauchen oder herstellen.

## Daten
Produkte, Rezepte, Maschinen, Docks und alle Zahlen stehen in
`assets/data/factory_*.json`. Eine neue Maschine braucht nur einen neuen
Eintrag dort, keinen Code.

## Tests
- Logik: `godot --headless --path . -s res://tests/run_tests.gd`
- Editor-Eingaben (braucht ein Fenster): `godot --path . -s res://tests/integration/editor_input_check.gd`
